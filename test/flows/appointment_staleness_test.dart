import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/push/push_service.dart';

import '../support/fake_push.dart';
import '../support/pump_app.dart';

/// QA DEF-01: a visit the clinic cancelled or moved kept its old card on screen.
/// The app is told nothing when the clinic changes a visit, so every screen that
/// shows one has to re-read it instead of trusting what it drew before.
/// Lets the mock backend's latency elapse and the re-read land.
Future<void> _settle(WidgetTester tester) async {
  await pumpUi(tester, steps: 8);
  await tester.pumpAndSettle();
}

Future<void> _openUpcoming(WidgetTester tester) async {
  await pumpMoonlight(tester);
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
}

void main() {
  testWidgets('a visit the clinic cancelled leaves the list on the way back', (
    tester,
  ) async {
    await _openUpcoming(tester);
    expect(find.text('Dr. Karim Adel'), findsOneWidget);

    // The patient opens the visit; the clinic cancels it from its dashboard
    // while that detail screen is on top.
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cancelAppointment')), findsOneWidget);

    mockApiOf(tester).clinicCancels('apt-2');

    await tester.pageBack();
    await _settle(tester);

    // The card the list was still holding is not a visit any more.
    expect(find.text('Dr. Karim Adel'), findsNothing);
  });

  testWidgets('a visit the clinic cancelled is gone from the next visit tab', (
    tester,
  ) async {
    await _openUpcoming(tester);
    expect(find.text('Dr. Karim Adel'), findsOneWidget);

    // The patient walks away to search, and the clinic cancels the visit in the
    // meantime. The appointments tab kept the card it drew before.
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    mockApiOf(tester).clinicCancels('apt-2');

    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await _settle(tester);

    expect(find.text('Dr. Karim Adel'), findsNothing);
  });

  testWidgets('a visit the clinic moved shows its new time when opened again', (
    tester,
  ) async {
    await _openUpcoming(tester);
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();

    final visit = mockApiOf(tester);
    final moved = DateTime(
      visit.appointmentStart('apt-2').year,
      visit.appointmentStart('apt-2').month,
      visit.appointmentStart('apt-2').day,
      18,
    );
    visit.clinicMoves('apt-2', moved);

    // Away to another tab and back to the visit that was left open.
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await _settle(tester);

    expect(find.textContaining('6:00'), findsOneWidget);
    expect(find.textContaining('5:00'), findsNothing);
  });

  testWidgets(
    'a visit the clinic cancelled drops its change and cancel buttons',
    (tester) async {
      await _openUpcoming(tester);
      await tester.tap(find.text('Dr. Karim Adel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reschedule')), findsOneWidget);

      mockApiOf(tester).clinicCancels('apt-2', reason: 'Doctor emergency');

      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.event_note_outlined));
      await _settle(tester);

      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Cancelled by the clinic'), findsOneWidget);
      expect(find.byKey(const Key('reschedule')), findsNothing);
      expect(find.byKey(const Key('cancelAppointment')), findsNothing);
    },
  );

  testWidgets(
    'a push about a visit re-reads it without the banner being tapped',
    (tester) async {
      final push = FakePushService();
      addTearDown(push.foregroundController.close);
      await pumpMoonlight(
        tester,
        overrides: [pushServiceProvider.overrideWithValue(push)],
      );
      await tester.tap(find.byIcon(Icons.event_note_outlined));
      await tester.pumpAndSettle();
      await signInViaUi(tester);

      // The patient sits on the visit; the clinic cancels it and the server sends
      // a push about it.
      await tester.tap(find.text('Dr. Karim Adel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cancelAppointment')), findsOneWidget);

      mockApiOf(tester).clinicCancels('apt-2');
      push.foregroundController.add(
        const ForegroundPush(
          appointmentId: 'apt-2',
          body: 'Your visit changed',
        ),
      );
      await _settle(tester);

      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.byKey(const Key('cancelAppointment')), findsNothing);
    },
  );

  testWidgets('a cancel the server refuses re-reads the visit it refused', (
    tester,
  ) async {
    await _openUpcoming(tester);
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();

    // The clinic cancelled it a moment ago; the app still shows the buttons.
    mockApiOf(tester).clinicCancels('apt-2');

    await tester.tap(find.byKey(const Key('cancelAppointment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmCancel')));
    await _settle(tester);

    // The refusal is explained, and the screen stops offering what cannot work.
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.byKey(const Key('cancelAppointment')), findsNothing);
    expect(find.byKey(const Key('reschedule')), findsNothing);
  });
}

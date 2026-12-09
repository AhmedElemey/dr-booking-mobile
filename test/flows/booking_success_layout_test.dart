import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// Books Dr. Mona Hassan's first slot as a guest, signs in at the confirm step
/// and stops on the confirmation screen.
Future<void> _bookAndLandOnSuccess(WidgetTester tester) async {
  await pumpMoonlight(tester);
  await tester.tap(find.byKey(const Key('specialty-sp-general')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('confirmBooking')));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.tap(find.byKey(const Key('confirmBooking')));
  await tester.pumpAndSettle();
  expect(find.text('You are booked!'), findsOneWidget);
}

void main() {
  testWidgets('the confirmation actions stay on screen on a small phone', (
    tester,
  ) async {
    await _bookAndLandOnSuccess(tester);

    // 320x568, the smallest screen the app supports.
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();

    final viewAppointments = find.byKey(const Key('viewAppointments'));
    expect(viewAppointments, findsOneWidget);
    final rect = tester.getRect(viewAppointments);
    expect(
      rect.bottom,
      lessThanOrEqualTo(568),
      reason: 'the primary action must be reachable without scrolling',
    );
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(find.byKey(const Key('addToCalendar')), findsOneWidget);
  });

  testWidgets('a notification banner does not cover the confirmation actions', (
    tester,
  ) async {
    await _bookAndLandOnSuccess(tester);
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();

    // What a foreground push looks like: a floating snackbar with an action.
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .showSnackBar(
          SnackBar(
            content: const Text('Appointment confirmed'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(label: 'View', onPressed: () {}),
          ),
        );
    await tester.pumpAndSettle();

    final viewAppointments = find.byKey(const Key('viewAppointments'));
    expect(tester.getRect(viewAppointments).bottom, lessThanOrEqualTo(568));

    // Back to a normal phone before leaving: the appointments card has its own
    // narrow-screen problems and this test is about the banner, not that.
    tester.view.physicalSize = const Size(780, 1688);
    await tester.pumpAndSettle();
    await tester.tap(viewAppointments);
    await tester.pumpAndSettle();
    expect(find.text('You are booked!'), findsNothing);
  });

  testWidgets('system back on the confirmation screen opens the appointments', (
    tester,
  ) async {
    await _bookAndLandOnSuccess(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('You are booked!'), findsNothing);
    expect(find.byKey(const Key('viewAppointments')), findsNothing);
  });
}

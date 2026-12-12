import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// QA (verified on the test build, 13 Dec): with the visit Confirmed, the patient
/// left the detail screen on screen, backgrounded the app, the clinic moved the
/// visit from 12:00 to 12:30, and on resume the detail still showed the old time
/// with no banner. The list was fresh; only the open detail was stale.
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

Future<void> _resume(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pump();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await _settle(tester);
}

void main() {
  testWidgets('after a resume the list and the open visit agree', (
    tester,
  ) async {
    await _openUpcoming(tester);
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();

    final visit = mockApiOf(tester);
    final start = visit.appointmentStart('apt-2');
    visit.clinicMoves(
      'apt-2',
      DateTime(start.year, start.month, start.day, 18),
    );

    await _resume(tester);
    expect(find.textContaining('6:00'), findsOneWidget);

    await tester.pageBack();
    await _settle(tester);
    expect(find.textContaining('6:00'), findsOneWidget);
    expect(find.textContaining('5:00'), findsNothing);
  });
}

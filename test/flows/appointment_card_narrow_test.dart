import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// Books a slot as a guest, signs in at the confirm step and lands on the
/// appointments list.
Future<void> _bookAndOpenAppointments(WidgetTester tester) async {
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
  await tester.tap(find.byKey(const Key('viewAppointments')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the appointment card fits a 320dp phone without overflowing', (
    tester,
  ) async {
    await _bookAndOpenAppointments(tester);

    // 320x568, the smallest screen the app supports.
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('appointmentClinic')), findsWidgets);
    expect(
      tester.takeException(),
      isNull,
      reason: 'the card must lay out inside the screen at 320dp',
    );
  });
}

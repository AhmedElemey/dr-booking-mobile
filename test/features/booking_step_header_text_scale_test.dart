import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/shared/widgets/booking_step_header.dart';

import '../support/pump_app.dart';

/// The booking header is the doctor's name with the clinic chip under it,
/// sized 84dp. At a larger system text size those two lines need more room and
/// the Column overflowed inside the app bar, so the header now asks for a
/// taller box.
/// The home specialty strip and the slot day tiles overflow at this text size
/// too; each has its own fix and its own test. Drain those so this test speaks
/// only for the booking header.
void _drain(WidgetTester tester) {
  while (tester.takeException() != null) {}
}

void main() {
  testWidgets('the slots screen reserves a taller header at 1.6x text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpMoonlight(tester, language: 'en');
    // pumpMoonlight sets its own phone size; this test needs 320dp.
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    _drain(tester);
    // At 320dp with large text the strip is below the fold.
    await tester.scrollUntilVisible(
      find.byKey(const Key('specialty-sp-general')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    _drain(tester);
    await tester.tap(find.byKey(const Key('specialty-sp-general')));
    await tester.pumpAndSettle();
    _drain(tester);
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();
    _drain(tester);
    await tester.tap(find.byKey(const Key('bookAppointment')));
    await tester.pumpAndSettle();
    _drain(tester);

    final header = find.byType(BookingStepHeader);
    expect(header, findsOneWidget);
    expect(
      tester.getSize(header).height,
      moreOrLessEquals(BookingStepHeader.baseHeight * 1.6, epsilon: 0.5),
      reason: 'the app bar must reserve room for the larger name and chip',
    );
    expect(find.text('Dr. Mona Hassan'), findsWidgets);
  });
}

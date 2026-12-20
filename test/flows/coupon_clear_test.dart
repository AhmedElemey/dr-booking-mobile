import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/hidden_price_doctors.dart';
import '../support/pump_app.dart';

/// Home, doctors list, first doctor, first slot, then the confirm screen.
Future<void> _toConfirm(WidgetTester tester) async {
  containerOf(tester).read(routerProvider).go('/doctors');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a coupon code can be emptied with one tap and replaced (P-02)', (
    tester,
  ) async {
    // The coupon box is kept only where the doctor hides the price.
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [hiddenPriceDoctors()],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);
    await _scrollTo(tester, const Key('couponField'));

    await tester.enterText(find.byKey(const Key('couponField')), 'WELCOME10');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // One tap empties the field, whatever the keyboard did with the old code.
    await tester.tap(find.byKey(const Key('clearCoupon')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('couponField')))
          .controller!
          .text,
      '',
    );

    await tester.enterText(find.byKey(const Key('couponField')), 'NOPE123');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('couponField')))
          .controller!
          .text,
      'NOPE123',
    );
    expect(find.text("This code does not exist."), findsOneWidget);
  });
}

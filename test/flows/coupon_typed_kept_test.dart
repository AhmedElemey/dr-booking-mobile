import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// C10: a coupon code that was typed but never applied must survive the sign-in
/// a guest takes from the confirm step, and must not be applied by itself.
void main() {
  testWidgets('a typed coupon survives the sign-in and waits to be applied', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(promotions: true))],
    );

    Future<void> scrollTo(Key key) async {
      await tester.scrollUntilVisible(
        find.byKey(key),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    // A guest books up to the confirm step.
    await tester.tap(find.byKey(const Key('specialty-sp-general')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Check-up'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('bookAppointment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ChoiceChip).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('continueToConfirm')));
    await tester.pumpAndSettle();

    // He types a code and does not press apply.
    await scrollTo(const Key('couponField'));
    await tester.enterText(find.byKey(const Key('couponField')), 'SMILE20');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('couponMessage')), findsNothing);

    // He signs in from here.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);

    // The code is still in the field, and it was not applied by itself.
    await scrollTo(const Key('couponField'));
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('couponField')))
          .controller!
          .text,
      'SMILE20',
    );
    expect(find.byKey(const Key('couponMessage')), findsNothing);

    // Pressing apply is what checks it.
    await tester.tap(find.byKey(const Key('applyCoupon')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('couponMessage')), findsOneWidget);
  });
}

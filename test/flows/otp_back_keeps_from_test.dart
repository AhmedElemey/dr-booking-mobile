import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/booking/presentation/confirm_booking_screen.dart';

import '../support/pump_app.dart';

/// C1: going back from the code step must not replace the address the patient
/// was going to with the page the address bar happens to show, or the booking
/// he was in the middle of is lost.
void main() {
  testWidgets('going back from the code step keeps the booking', (
    tester,
  ) async {
    await pumpMoonlight(tester);

    Finder body() => find
        .descendant(
          of: find.byType(ConfirmBookingScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    // A guest books up to the confirm step and fills it.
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
    await tester.tap(find.byKey(const Key('service-svc-cleaning')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('noteField')),
      200,
      scrollable: body(),
    );
    await tester.enterText(
      find.byKey(const Key('noteField')),
      'Sensitive tooth',
    );
    await tester.pumpAndSettle();

    // He asks for a code, and the code step knows he was on his way back here.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phoneField')), '01012345678');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    // The browser's Back: the address goes to the page underneath, and the code
    // step comes back through the redirect.
    containerOf(tester).read(routerProvider).go('/doctors/mona-hassan/slots');
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otpField')), '123456');
    await pumpUi(tester);
    await tester.pumpAndSettle();

    // The confirm step opens again, with what he had already filled.
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('service-svc-cleaning')))
          .selected,
      isTrue,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('noteField')),
      200,
      scrollable: body(),
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('noteField')))
          .controller!
          .text,
      'Sensitive tooth',
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/booking/presentation/booking_providers.dart';
import 'package:moonlight/features/booking/presentation/confirm_booking_screen.dart';
import 'package:moonlight/features/insurance/domain/insurance.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// B22: a guest who signs in from the confirm step must come back to the note,
/// the visit type and «عرفتنا منين» he already filled, and the request must
/// carry all three.
void main() {
  testWidgets('the confirm step answers survive a guest sign-in', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(referralSource: true))],
    );

    // The screen's own list, not a scrollable left over from an earlier step.
    Finder body() => find
        .descendant(
          of: find.byType(ConfirmBookingScreen),
          matching: find.byType(Scrollable),
        )
        .first;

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

    // He fills the three answers this step owns.
    await tester.tap(find.byKey(const Key('service-svc-cleaning')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('referral-google')),
      200,
      scrollable: body(),
    );
    await tester.tap(find.byKey(const Key('referral-google')));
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

    // He signs in from here, and the router builds the step again on the way
    // back.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);

    // All three are still there.
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('service-svc-cleaning')))
          .selected,
      isTrue,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('referral-google')),
      200,
      scrollable: body(),
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('referral-google')))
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

    // And the booking the app sends carries them.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    final sent = mockApiOf(tester).lastBookingBody!;
    expect(sent['serviceId'], 'svc-cleaning');
    expect(sent['patientNote'], 'Sensitive tooth');
    expect(sent['referralSource'], 'google');

    // The success screen starts its own refreshes; let them finish so no timer
    // outlives the widget tree.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // The draft goes with the booking, so nothing of it is left behind.
    expect(containerOf(tester).read(bookingDraftProvider), isNull);
  });

  testWidgets('a note and the insurance are both kept, and both sent', (
    tester,
  ) async {
    // The two halves of the draft are written by two different calls; one must
    // not wipe what the other kept.
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(insurance: true))],
    );

    Finder body() => find
        .descendant(
          of: find.byType(ConfirmBookingScreen),
          matching: find.byType(Scrollable),
        )
        .first;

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

    // The guest fills the insurance card and the note.
    await tester.scrollUntilVisible(
      find.byKey(const Key('useInsurance')),
      200,
      scrollable: body(),
    );
    await tester.tap(find.byKey(const Key('useInsurance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insurerField')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownMenuItem<InsuranceProvider>).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('memberNumberField')), 'M-1');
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
    final insurerId = containerOf(tester)
        .read(bookingDraftProvider)!
        .insurer!
        .id;

    // He signs in from here.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);

    // Both halves are still in the draft, and both go with the booking.
    final kept = containerOf(tester).read(bookingDraftProvider)!;
    expect(kept.note, 'Sensitive tooth');
    expect(kept.useInsurance, isTrue);
    expect(kept.insurer?.id, insurerId);
    expect(kept.insuranceMemberNumber, 'M-1');

    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    final sent = mockApiOf(tester).lastBookingBody!;
    expect(sent['patientNote'], 'Sensitive tooth');
    expect((sent['insurance'] as Map)['providerId'], insurerId);
    expect((sent['insurance'] as Map)['memberNumber'], 'M-1');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/booking/presentation/booking_providers.dart';
import 'package:moonlight/features/insurance/domain/insurance.dart';

import '../support/pump_app.dart';

/// The rest of B22: the visit mode, the insurance fields and the family member
/// lived only in the confirm screen's widget state, so the screen the router
/// builds after a guest signs in came back without them.
void main() {
  Future<void> toConfirm(WidgetTester tester) async {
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

  Future<void> scrollTo(WidgetTester tester, Key key) async {
    await tester.scrollUntilVisible(
      find.byKey(key),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a guest keeps the visit mode and the insurance fields', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await toConfirm(tester);

    // A guest picks a video visit and fills the insurance card.
    await tester.tap(find.text('Video consultation'));
    await tester.pumpAndSettle();
    await scrollTo(tester, const Key('useInsurance'));
    await tester.tap(find.byKey(const Key('useInsurance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insurerField')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownMenuItem<InsuranceProvider>).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('memberNumberField')), 'M-1');
    await tester.pumpAndSettle();
    final insurerId = containerOf(tester)
        .read(bookingDraftProvider)!
        .insurer!
        .id;

    // He signs in from here, and the router builds the step again.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);

    // The visit mode and the card are still there.
    await scrollTo(tester, const Key('visitMode'));
    expect(
      tester
          .widget<SegmentedButton<AppointmentMode>>(
            find.byKey(const Key('visitMode')),
          )
          .selected,
      {AppointmentMode.video},
    );
    await scrollTo(tester, const Key('useInsurance'));
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('useInsurance')))
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('memberNumberField')))
          .controller!
          .text,
      'M-1',
    );
    expect(
      containerOf(tester).read(bookingDraftProvider)!.insurer?.id,
      insurerId,
    );

    // And the booking carries them.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    final sent = mockApiOf(tester).lastBookingBody!;
    expect(sent['mode'], 'Video');
    expect((sent['insurance'] as Map)['providerId'], insurerId);
    expect((sent['insurance'] as Map)['memberNumber'], 'M-1');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('a family member picked at the confirm step survives a rebuild', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await toConfirm(tester);

    // The picker is not shown to a guest, so he signs in first.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await scrollTo(tester, const Key('for-fam-1'));
    await tester.tap(find.byKey(const Key('for-fam-1')));
    await tester.pumpAndSettle();
    expect(
      containerOf(tester).read(bookingDraftProvider)!.familyMember?.id,
      'fam-1',
    );

    // The router builds the step again, as it does after a sign-in.
    containerOf(tester).read(routerProvider).go('/');
    await tester.pumpAndSettle();
    containerOf(tester).read(routerProvider).go('/booking/confirm');
    await tester.pumpAndSettle();
    await scrollTo(tester, const Key('for-fam-1'));
    expect(
      tester.widget<ChoiceChip>(find.byKey(const Key('for-fam-1'))).selected,
      isTrue,
    );

    // And the booking is for that member.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    expect(mockApiOf(tester).lastBookingBody!['familyMemberId'], 'fam-1');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}

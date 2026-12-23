import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/insurance/domain/insurance.dart';

import '../support/pump_app.dart';

/// A repository that refuses the booking the way the API does when the patient
/// already holds a booking with this doctor that day.
class _RefusingAppointments extends AppointmentsRepository {
  _RefusingAppointments() : super(Dio());

  int attempts = 0;

  @override
  ApiResult<Appointment> book({
    required String slotId,
    String? serviceId,
    String? note,
    String? familyMemberId,
    AppointmentMode? mode,
    InsuranceChoice? insurance,
    String? couponCode,
    String? referralSource,
  }) async {
    attempts++;
    return const Left(
      Failure(code: 'BOOKING_LIMIT', statusCode: 409, reason: 'sameDoctorDay'),
    );
  }
}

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

void main() {
  testWidgets('a refused booking keeps its reason next to the retry', (
    tester,
  ) async {
    final repo = _RefusingAppointments();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    expect(repo.attempts, 1);

    // The reason is next to the button, in the bar, not in a fading snackbar...
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byKey(const Key('bookingFailureBanner')), findsOneWidget);
    expect(find.byKey(const Key('bookingFailureReason')), findsOneWidget);
    final button = tester.getRect(find.byKey(const Key('confirmBooking')));
    final banner = tester.getRect(
      find.byKey(const Key('bookingFailureBanner')),
    );
    expect(banner.bottom, lessThanOrEqualTo(button.top));
    expect(button.top - banner.bottom, lessThan(40));

    // ...and it is still there ten seconds later, when a snackbar would be gone.
    await tester.pump(const Duration(seconds: 10));
    expect(find.byKey(const Key('bookingFailureReason')), findsOneWidget);
    expect(find.byKey(const Key('bookingFailureRetry')), findsOneWidget);
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);
  });
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/insurance/domain/insurance.dart';

import '../support/pump_app.dart';

/// A repository whose booking never reaches the API, the way a dropped
/// connection behaves.
class _OfflineAppointments extends AppointmentsRepository {
  _OfflineAppointments() : super(Dio());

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
    return const Left(Failure(code: Failure.network));
  }
}

Future<void> _toConfirm(WidgetTester tester) async {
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
}

void main() {
  testWidgets('an offline booking says so and keeps the draft', (tester) async {
    final repo = _OfflineAppointments();
    await pumpMoonlight(
      tester,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await _toConfirm(tester);

    // A guest signs in at the confirm step, then the network is gone.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(repo.attempts, 1);
    // The failure is announced where the patient is looking, not only at the
    // bottom of the scrolling body.
    expect(
      find.widgetWithText(
        SnackBar,
        "Can't reach Dr-booking. Check your connection and try again.",
      ),
      findsOneWidget,
    );
    // Nothing was lost: the confirm screen and its button are still there, so
    // the retry is one tap.
    expect(find.byKey(const Key('confirmBooking')), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);
  });
}

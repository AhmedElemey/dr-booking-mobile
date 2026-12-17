import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';

import '../support/pump_app.dart';

/// A repository that refuses the booking the way the API does when the account
/// on the server has no name yet.
class _NameRequiredAppointments extends AppointmentsRepository {
  _NameRequiredAppointments() : super(Dio());

  int attempts = 0;

  @override
  ApiResult<Appointment> book({
    required String slotId,
    String? serviceId,
    String? note,
    String? familyMemberId,
    AppointmentMode? mode,
    dynamic insurance,
    String? couponCode,
  }) async {
    attempts++;
    return const Left(Failure(code: 'PATIENT_NAME_REQUIRED', statusCode: 400));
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
  // The server refuses a booking from an account with no name; the app cannot
  // retry it away, so it takes the patient to the name step instead.
  testWidgets('a booking refused for a missing name opens the name step', (
    tester,
  ) async {
    final repo = _NameRequiredAppointments();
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
    expect(find.text('One last thing'), findsOneWidget);
    expect(find.text('Tell the clinic who to expect.'), findsOneWidget);
  });
}

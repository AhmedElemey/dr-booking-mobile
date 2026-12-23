import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';

import '../support/fixtures.dart';
import '../support/pump_app.dart';

/// The server refuses the first booking because the account has no name, then
/// accepts it once the name is on the account.
class _NameRequiredOnce extends AppointmentsRepository {
  _NameRequiredOnce() : super(Dio());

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
    String? referralSource,
  }) async {
    attempts++;
    if (attempts == 1) {
      return const Left(
        Failure(code: 'PATIENT_NAME_REQUIRED', statusCode: 400),
      );
    }
    return right(Appointment.fromJson(appointmentJson()));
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
  // The API refuses a booking from an account with no name, so the step that
  // books asks for the name instead of leaving a button that cannot succeed.
  testWidgets('a booking refused for a missing name asks for it in the step', (
    tester,
  ) async {
    final repo = _NameRequiredOnce();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    // The field is not there while the account has a name.
    expect(find.byKey(const Key('patientNameField')), findsNothing);

    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(repo.attempts, 1);
    expect(find.byKey(const Key('patientNameField')), findsOneWidget);
    // The refusal's reason is in the bar above the button (the same bar every
    // other refusal uses), so the step explains itself as well as asking.

    // With the name given, the same button books.
    await tester.enterText(
      find.byKey(const Key('patientNameField')),
      'نور سمير',
    );
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(repo.attempts, 2);
    expect(find.text('You are booked!'), findsOneWidget);
  });

  // A booking for a family member carries that member's name, so the account
  // holder is not asked for his.
  testWidgets(
    'a booking for a family member does not ask for the holder name',
    (tester) async {
      final repo = _NameRequiredOnce();
      await pumpMoonlight(
        tester,
        phase2: true,
        overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.tap(find.byIcon(Icons.event_note_outlined));
      await tester.pumpAndSettle();
      await signInViaUi(tester);
      await _toConfirm(tester);

      await tester.scrollUntilVisible(
        find.byKey(const Key('for-fam-1')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('for-fam-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmBooking')));
      await tester.pumpAndSettle();

      expect(repo.attempts, 1);
      expect(find.byKey(const Key('patientNameField')), findsNothing);
    },
  );
}

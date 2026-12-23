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

/// Remembers the answer the screen sent, so the test can prove which code left the app.
class _RecordingAppointments extends AppointmentsRepository {
  _RecordingAppointments() : super(Dio());

  String? sent;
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
    sent = referralSource;
    return const Left(Failure(code: Failure.network));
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

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the answer is sent as its code, and skipping it sends nothing', (
    tester,
  ) async {
    final repo = _RecordingAppointments();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    // Optional: the booking goes through with no answer at all.
    await _scrollTo(tester, find.byKey(const Key('confirmBooking')));
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    expect(repo.attempts, 1);
    expect(repo.sent, isNull);

    // With an answer, the code the backend counts travels.
    await _scrollTo(tester, find.byKey(const Key('referral-instagram')));
    await tester.tap(find.byKey(const Key('referral-instagram')));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.byKey(const Key('confirmBooking')));
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    expect(repo.sent, 'instagram');
  });

  testWidgets('with the switch off there is no question on the screen', (
    tester,
  ) async {
    final repo = _RecordingAppointments();
    await pumpMoonlight(
      tester,
      phase2: false,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    expect(find.byKey(const Key('referral-google')), findsNothing);
  });
}

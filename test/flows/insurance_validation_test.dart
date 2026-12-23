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

/// Counts the requests that reach the API, so "nothing happened" can be told
/// apart from "a request was sent".
class _CountingAppointments extends AppointmentsRepository {
  _CountingAppointments() : super(Dio());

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
  testWidgets('insurance on with empty fields says so where the fields are', (
    tester,
  ) async {
    final repo = _CountingAppointments();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    await _scrollTo(tester, const Key('useInsurance'));
    await tester.tap(find.byKey(const Key('useInsurance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    // No request went out and the button is not stuck on a spinner...
    expect(repo.attempts, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // ...and the reason is on screen, next to the empty fields.
    expect(find.byKey(const Key('insuranceError')), findsOneWidget);
    expect(
      find.text('Choose the company and enter your member number.'),
      findsOneWidget,
    );
    final field = tester.getRect(find.byKey(const Key('insurerField')));
    final message = tester.getRect(find.byKey(const Key('insuranceError')));
    expect(message.top, greaterThan(field.top));
    expect(message.bottom - field.bottom, lessThan(400));
  });

  testWidgets('a filled insurance form is sent', (tester) async {
    final repo = _CountingAppointments();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    await _scrollTo(tester, const Key('useInsurance'));
    await tester.tap(find.byKey(const Key('useInsurance')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insurerField')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownMenuItem<InsuranceProvider>).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('memberNumberField')), 'M-1');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('insuranceError')), findsNothing);
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(repo.attempts, 1);
  });
}

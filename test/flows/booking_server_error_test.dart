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

/// A repository whose booking always fails the way a server error does.
class _FailingAppointments extends AppointmentsRepository {
  _FailingAppointments() : super(Dio());

  final bodies = <Map<String, Object?>>[];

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
    bodies.add({'slotId': slotId});
    return Left(Failure(code: 'INTERNAL_ERROR', statusCode: 500));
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
  testWidgets('a server error says so on screen and never books', (
    tester,
  ) async {
    final repo = _FailingAppointments();
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [appointmentsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    // Nothing is scrolled: the patient is looking at the confirm button.
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(repo.bodies, hasLength(1));
    // The failure is visible where the patient is, not only at the end of the
    // form, and it offers a way to try again. The reason stays in the bar above
    // the button instead of a snackbar that fades and leaves a dead button.
    expect(find.byKey(const Key('bookingFailureBanner')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('bookingFailureBanner')),
        matching: find.text(
          'Our servers had a problem. Please try again shortly.',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    // It is still there long after a snackbar would have gone.
    await tester.pump(const Duration(seconds: 10));
    expect(find.byKey(const Key('bookingFailureBanner')), findsOneWidget);
    // They are still on the confirm step and no booking was made.
    expect(find.widgetWithText(AppBar, 'Confirm booking'), findsOneWidget);
    expect(find.text('You are booked!'), findsNothing);

    // Trying again re-sends the same request.
    await tester.tap(find.byKey(const Key('bookingFailureRetry')));
    await tester.pumpAndSettle();
    expect(repo.bodies, hasLength(2));
    expect(find.text('You are booked!'), findsNothing);
  });
}

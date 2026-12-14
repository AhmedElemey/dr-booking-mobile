import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/network/paged.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/shared/widgets/error_view.dart';

import '../support/pump_app.dart';

/// A repository whose appointment list fails the way a 500 does, and answers
/// properly again once [healed] is turned on.
class _FailingAppointments extends AppointmentsRepository {
  _FailingAppointments(super.dio);

  int calls = 0;
  bool healed = false;

  @override
  ApiResult<Paged<Appointment>> list(
    AppointmentScope scope, {
    int page = 1,
  }) async {
    calls++;
    if (healed) return super.list(scope, page: page);
    return const Left(Failure(code: 'INTERNAL_ERROR', statusCode: 500));
  }
}

void main() {
  testWidgets('a failed appointments fetch says so, and offers the retry', (
    tester,
  ) async {
    late _FailingAppointments appointments;
    await pumpMoonlight(
      tester,
      overrides: [
        appointmentsRepositoryProvider.overrideWith(
          (ref) => appointments = _FailingAppointments(ref.watch(dioProvider)),
        ),
      ],
    );

    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);

    // The list names the failure and offers the retry instead of reading as
    // "you have no visits".
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Dr. Mona Hassan'), findsNothing);
  });

  testWidgets('the retry fetches the list again and shows the visits', (
    tester,
  ) async {
    late _FailingAppointments appointments;
    await pumpMoonlight(
      tester,
      overrides: [
        appointmentsRepositoryProvider.overrideWith(
          (ref) => appointments = _FailingAppointments(ref.watch(dioProvider)),
        ),
      ],
    );

    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);

    expect(find.byType(ErrorView), findsOneWidget);
    final callsBefore = appointments.calls;

    appointments.healed = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(appointments.calls, greaterThan(callsBefore));
    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Dr. Mona Hassan'), findsOneWidget);
  });
}

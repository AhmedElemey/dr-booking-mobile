import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/features/doctor/data/doctor_repository.dart';
import 'package:moonlight/features/doctor/domain/doctor_slots.dart';

import '../support/pump_app.dart';

/// A repository whose slot fetch fails, the way a 500 or a dropped request does.
class _FailingSlots extends DoctorRepository {
  _FailingSlots(super.dio);

  @override
  ApiResult<DoctorSlots> slots(
    String idOrSlug, {
    required DateTime from,
  }) async => const Left(Failure(code: 'INTERNAL_ERROR', statusCode: 500));
}

void main() {
  testWidgets('a failed slot fetch says it failed, and offers the retry', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [
        doctorRepositoryProvider.overrideWith(
          (ref) => _FailingSlots(ref.watch(dioProvider)),
        ),
      ],
    );
    containerOf(tester).read(routerProvider).go('/doctors');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bookAppointment')));
    await tester.pumpAndSettle();

    // The pane names what failed instead of showing a bare retry button that
    // reads like "this day has no times".
    expect(find.byKey(const Key('slotsError')), findsOneWidget);
    expect(find.byKey(const Key('errorTitle')), findsOneWidget);
    expect(find.text("Couldn't load the times."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    // It is an error, not the empty state.
    expect(
      find.text('No available times right now. Please check again later.'),
      findsNothing,
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/appointments/presentation/appointments_providers.dart';

import '../support/pump_app.dart';

/// A visit the clinic has not approved yet, three days from now.
Appointment pendingAhead() {
  final start = DateTime.now().toUtc().add(const Duration(days: 3));
  final local = start.add(const Duration(hours: 2));
  String two(int n) => n.toString().padLeft(2, '0');
  String stamp(DateTime d) =>
      '${d.year}-${two(d.month)}-${two(d.day)}T${two(d.hour)}:${two(d.minute)}:00';
  return Appointment.fromJson({
    'id': 'apt-pending',
    'status': 'Pending',
    'slotId': 'slot-pending',
    'startsAt': start.toIso8601String(),
    'endsAt': start.add(const Duration(minutes: 30)).toIso8601String(),
    'startsAtLocal': stamp(local),
    'timezone': 'Africa/Cairo',
    'doctor': {
      'id': 'doc-1',
      'slug': 'mona-hassan',
      'name': 'Dr. Mona Hassan',
      'photoUrl': null,
    },
    'clinic': {
      'id': 'clinic-1',
      'name': 'Nile Smile',
      'address': '12 Road 9, Maadi',
      'phone': '+20227000000',
    },
    'patientNote': null,
  });
}

void main() {
  test('a pending visit ahead of its slot can be rescheduled', () {
    expect(pendingAhead().canReschedule, isTrue);
    expect(pendingAhead().canCancel, isTrue);
  });

  test('a pending visit already past keeps neither action', () {
    final past = pendingAhead();
    final stale = Appointment.fromJson({
      'id': past.id,
      'status': 'Pending',
      'slotId': past.slotId,
      'startsAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 1))
          .toIso8601String(),
      'endsAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(hours: 23))
          .toIso8601String(),
      'startsAtLocal': '2026-01-01T09:00:00',
      'timezone': 'Africa/Cairo',
      'doctor': {'id': 'doc-1', 'name': 'Dr. Mona Hassan'},
      'clinic': {'id': 'clinic-1', 'name': 'Nile Smile'},
    });
    expect(stale.canReschedule, isFalse);
    expect(stale.canCancel, isFalse);
  });

  testWidgets('a pending visit offers Reschedule as well as Cancel', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      phase2: true,
      overrides: [
        appointmentProvider('apt-pending')
            .overrideWith((ref) async => pendingAhead()),
      ],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.pumpAndSettle();

    containerOf(tester).read(routerProvider).go('/appointments/apt-pending');
    await tester.pumpAndSettle();

    expect(find.text('Pending'), findsOneWidget);
    expect(find.byKey(const Key('reschedule')), findsOneWidget);
    expect(find.byKey(const Key('cancelAppointment')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reschedule')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a new time'), findsOneWidget);
  });
}

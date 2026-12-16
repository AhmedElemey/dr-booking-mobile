import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/network/paged.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';

import '../support/pump_app.dart';

/// A past visit that carries a note, which is one of the things the server
/// refuses a self-delete on (`ACCOUNT_DELETE_REQUIRES_SUPPORT`).
Appointment pastVisitWithNote() {
  final start = DateTime.now().toUtc().subtract(const Duration(days: 20));
  final local = start.add(const Duration(hours: 2));
  String two(int n) => n.toString().padLeft(2, '0');
  String stamp(DateTime d) =>
      '${d.year}-${two(d.month)}-${two(d.day)}T${two(d.hour)}:${two(d.minute)}:00';
  return Appointment.fromJson({
    'id': 'apt-past-note',
    'status': 'Completed',
    'slotId': 'slot-past',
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
    'patientNote': 'Please call before the visit',
  });
}

/// A past visit the clinic cancelled, carrying a reason and no note: the
/// website counts that as clinic history too.
Appointment pastVisitWithCancelReason() {
  final start = DateTime.now().toUtc().subtract(const Duration(days: 12));
  final local = start.add(const Duration(hours: 2));
  String two(int n) => n.toString().padLeft(2, '0');
  String stamp(DateTime d) =>
      '${d.year}-${two(d.month)}-${two(d.day)}T${two(d.hour)}:${two(d.minute)}:00';
  return Appointment.fromJson({
    'id': 'apt-past-cancelled',
    'status': 'Cancelled',
    'slotId': 'slot-past-2',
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
    'cancelledBy': 'Clinic',
    'cancelReason': 'The doctor was called away',
  });
}

/// Serves one past visit with a note, and nothing else.
class _PastVisitsWithNote extends AppointmentsRepository {
  _PastVisitsWithNote({this.cancelReasonOnly = false}) : super(Dio());

  /// Serve the cancelled visit instead of the noted one.
  final bool cancelReasonOnly;

  @override
  ApiResult<Paged<Appointment>> list(
    AppointmentScope scope, {
    int page = 1,
  }) async => scope == AppointmentScope.past
      ? right(
          Paged<Appointment>(
            items: [
              cancelReasonOnly
                  ? pastVisitWithCancelReason()
                  : pastVisitWithNote(),
            ],
            page: 1,
            pageSize: AppointmentsRepository.pageSize,
            totalCount: 1,
          ),
        )
      : right(
          Paged<Appointment>(
            items: const [],
            page: 1,
            pageSize: AppointmentsRepository.pageSize,
            totalCount: 0,
          ),
        );
}

Future<void> _openSettings(
  WidgetTester tester, {
  String language = 'en',
  List<Override> overrides = const [],
}) async {
  await pumpMoonlight(
    tester,
    language: language,
    phase2: true,
    overrides: overrides,
  );
  tester.view.physicalSize = const Size(780, 1626);
  tester.view.devicePixelRatio = 2;
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'a note on a past visit is explained before the confirm step, and no '
    'deletion is attempted',
    (tester) async {
      await _openSettings(
        tester,
        overrides: [
          appointmentsRepositoryProvider.overrideWithValue(
            _PastVisitsWithNote(),
          ),
        ],
      );

      await tester.tap(find.byKey(const Key('deleteAccount')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('deleteAccountBlocked')), findsOneWidget);
      expect(
        find.byKey(const Key('confirmDeleteAccount')),
        findsNothing,
        reason: 'the patient is not offered a delete that cannot happen',
      );
      final body = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .join(' ');
      expect(body, contains("can't be deleted right now"));
      expect(body, contains('Nothing has been deleted'));
      expect(body, contains('Call support'));

      await tester.tap(find.byKey(const Key('closeBlockedDelete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('deleteAccountBlocked')), findsNothing);
      expect(find.byKey(const Key('deleteAccount')), findsOneWidget);
    },
  );

  testWidgets('the server refusal says the account was not deleted', (
    tester,
  ) async {
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('deleteAccount')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteAccount')));
    await tester.pumpAndSettle();

    final snack = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    expect(snack, contains('Your account was not deleted'));
    expect(snack, contains('clinic history'));
  });

  testWidgets('a past visit with only a cancellation reason is explained too', (
    tester,
  ) async {
    await _openSettings(
      tester,
      overrides: [
        appointmentsRepositoryProvider.overrideWithValue(
          _PastVisitsWithNote(cancelReasonOnly: true),
        ),
      ],
    );

    await tester.tap(find.byKey(const Key('deleteAccount')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deleteAccountBlocked')), findsOneWidget);
    expect(find.byKey(const Key('confirmDeleteAccount')), findsNothing);
    final body = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    expect(body, contains('cancellation reason'));
    expect(body, contains('Nothing has been deleted'));
  });
}

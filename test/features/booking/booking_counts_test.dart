import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/paged_notifier.dart';
import 'package:moonlight/core/theme/app_tokens.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/booking/presentation/booking_limits.dart';

import '../../support/fixtures.dart';

Appointment _appointment({
  String id = 'apt-1',
  String status = 'Confirmed',
  String clinic = 'clinic-1',
}) {
  final json = appointmentJson(id: id, status: status);
  json['clinic'] = {...(json['clinic'] as Map<String, dynamic>), 'id': clinic};
  return Appointment.fromJson(json);
}

void main() {
  group('BookingCounts', () {
    test(
      'counts every active booking the server reports, not the loaded page',
      () {
        // Two bookings loaded so far, the server says the upcoming list holds six.
        final counts = BookingCounts([
          _appointment(id: 'a'),
          _appointment(id: 'b'),
        ], serverTotal: 6);

        expect(counts.total, 6);
        expect(counts.atTotalLimit, isTrue);
      },
    );

    test('falls back to the loaded rows when no server total is given', () {
      final counts = BookingCounts([_appointment(), _appointment(id: 'b')]);
      expect(counts.total, 2);
      expect(counts.atTotalLimit, isFalse);
    });

    test('the per-clinic count only counts that clinic', () {
      final counts = BookingCounts([
        _appointment(id: 'a', clinic: 'clinic-1'),
        _appointment(id: 'b', clinic: 'clinic-1'),
        _appointment(id: 'c', clinic: 'clinic-2'),
      ], serverTotal: 3);

      expect(counts.atClinic('clinic-1'), 2);
      expect(counts.atClinic('clinic-2'), 1);
      expect(counts.atClinic(null), 0);
      expect(counts.atClinicLimit('clinic-1'), isFalse);
      expect(counts.total, 3);
    });

    test('reaching the clinic limit is reported per clinic', () {
      final counts = BookingCounts([
        for (var i = 0; i < BookingLimits.perClinic; i++)
          _appointment(id: 'c$i', clinic: 'clinic-1'),
      ], serverTotal: BookingLimits.perClinic);

      expect(counts.atClinicLimit('clinic-1'), isTrue);
      expect(counts.atClinicLimit('clinic-2'), isFalse);
    });
  });

  test('a page keeps the server total as more pages load', () {
    final first = PagedState<Appointment>(
      items: [_appointment()],
      page: 1,
      hasMore: true,
      totalCount: 6,
    );
    expect(first.totalCount, 6);
    expect(first.copyWith(loadingMore: true).totalCount, 6);
    expect(
      first
          .copyWith(
            items: [
              _appointment(),
              _appointment(id: 'b'),
            ],
          )
          .totalCount,
      6,
    );
  });

  testWidgets('the counter on the screen shows the server total', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingCountsProvider.overrideWithValue(
            BookingCounts([_appointment()], serverTotal: BookingLimits.total),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: TotalBookingCounter()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // One booking loaded, the server reports the limit reached: the counter follows the server.
    expect(
      find.text(
        'حجوزاتك النشطة: ${BookingLimits.total} حجوزات من ${BookingLimits.total}',
      ),
      findsOneWidget,
    );
  });
}

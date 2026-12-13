import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/theme/app_tokens.dart';
import 'package:moonlight/features/booking/presentation/booking_limits.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  test('the limits are 3 per clinic and 6 in total', () {
    expect(BookingLimits.perClinic, 3);
    expect(BookingLimits.total, 6);
    const none = BookingCounts([]);
    expect(none.atTotalLimit, isFalse);
    expect(none.atClinicLimit('c'), isFalse);
  });

  testWidgets('the counter reads "4 of 6" in English and Arabic', (
    tester,
  ) async {
    for (final (locale, text) in [
      (const Locale('en'), 'Your active bookings: 4 of 6'),
      (const Locale('ar'), 'حجوزاتك النشطة: 4 حجوزات من 6'),
    ]) {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => BookingCounter(
              active: 4,
              max: 6,
              label: AppLocalizations.of(context)
                  .activeBookingsCounter(4, BookingLimits.total),
            ),
          ),
          locale: locale,
        ),
      );
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('the notice says which limit was reached', (tester) async {
    await tester.pumpWidget(_wrap(const BookingLimitNotice(clinicLimit: true)));
    expect(find.textContaining('3 active bookings at this clinic'), findsOne);
    await tester.pumpWidget(
      _wrap(const BookingLimitNotice(clinicLimit: false)),
    );
    expect(find.textContaining('6 active bookings in total'), findsOne);
    expect(find.byKey(const Key('limitGoAppointments')), findsOneWidget);
  });
}

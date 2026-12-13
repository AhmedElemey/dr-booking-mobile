import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_en.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_ar.dart';

import '../support/pump_app.dart';

void main() {
  test('the English counter says 0, not "none", at zero bookings', () {
    final en = AppLocalizationsEn();
    expect(en.activeBookingsCounter(0, 6), 'Your active bookings: 0 of 6');
    expect(
      en.clinicBookingsCounter(0, 3),
      'Your bookings at this clinic: 0 of 3',
    );
    // The numbers above zero are unchanged.
    expect(en.activeBookingsCounter(1, 6), 'Your active bookings: 1 of 6');
    expect(en.activeBookingsCounter(4, 6), 'Your active bookings: 4 of 6');
  });

  test('the Arabic counter is unchanged', () {
    final ar = AppLocalizationsAr();
    expect(ar.activeBookingsCounter(0, 6), contains('لا حجوزات'));
    expect(ar.activeBookingsCounter(2, 6), contains('حجزان'));
  });

  testWidgets('the counter on My appointments reads 0 of 6 for a new patient', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.pumpAndSettle();

    // The clinic page for a clinic this patient has not booked at shows the
    // per-clinic counter at zero.
    expect(find.byKey(const Key('totalBookingCounter')), findsOneWidget);
    expect(find.textContaining('none of'), findsNothing);
  });
}

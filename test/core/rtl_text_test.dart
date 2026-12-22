import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_ar.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_en.dart';
import 'package:moonlight/features/clinic/presentation/clinic_screen.dart';

/// Text a reader notices: Latin digits inside an Arabic sentence, and a city
/// printed twice in one line.
void main() {
  final ar = AppLocalizationsAr();

  test('the Arabic line counts the digits the Arabic way', () {
    expect(ar.otpSubtitle('+201011112222'), contains('٦ أرقام'));
    expect(ar.otpSubtitle('+201011112222'), isNot(contains('6 أرقام')));
  });

  test('the waiting-list help fits the date picker one line', () {
    // The date picker prints helpText on a single line and cuts a longer string
    // off with an ellipsis, which hid the rule at 390 dp in Arabic.
    final en = AppLocalizationsEn();
    expect(ar.waitingPickDayHelp.length, lessThanOrEqualTo(40));
    expect(en.waitingPickDayHelp.length, lessThanOrEqualTo(40));
  });

  test('a city that is also the region is printed once', () {
    expect(clinicWhere(null, 'Cairo', 'Cairo'), 'Cairo');
    expect(clinicWhere('القاهرة', 'Cairo', 'Cairo'), 'القاهرة · Cairo');
    expect(
      clinicWhere('1 Nile St', 'Cairo', 'Giza'),
      '1 Nile St · Cairo · Giza',
    );
    expect(clinicWhere('', '', null), '');
  });

  test('a city the address already names is not printed again', () {
    // Smile Care on the test backend: the address ends with the city, so the
    // clinic page read "12 Tahrir Square, Downtown, Cairo · Cairo".
    expect(
      clinicWhere('12 Tahrir Square, Downtown, Cairo', 'Cairo', 'Cairo'),
      '12 Tahrir Square, Downtown, Cairo',
    );
    expect(
      clinicWhere('١٢ ميدان التحرير، وسط البلد، القاهرة', 'القاهرة', 'القاهرة'),
      '١٢ ميدان التحرير، وسط البلد، القاهرة',
    );
    // The governorate still shows when the address names only the city.
    expect(
      clinicWhere('12 Tahrir Square, Cairo', 'Cairo', 'Giza'),
      '12 Tahrir Square, Cairo · Giza',
    );
  });
}

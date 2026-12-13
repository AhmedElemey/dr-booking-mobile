import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_ar.dart';
import 'package:moonlight/features/clinic/presentation/clinic_screen.dart';

/// Text a reader notices: Latin digits inside an Arabic sentence, and a city
/// printed twice in one line.
void main() {
  final ar = AppLocalizationsAr();

  test('the Arabic line counts the digits the Arabic way', () {
    expect(ar.otpSubtitle('+201011112222'), contains('٦ أرقام'));
    expect(ar.otpSubtitle('+201011112222'), isNot(contains('6 أرقام')));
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
}

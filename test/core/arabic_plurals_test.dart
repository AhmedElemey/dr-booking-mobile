import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/format/arabic_digits.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_ar.dart';

/// Arabic counts its nouns: one doctor, two doctors, three doctors are three
/// different words. A count glued to one word ("1 أطباء") is wrong to a reader.
void main() {
  // The Arabic UI renders numbers with Arabic-Indic digits.
  useArabicIndicDigits();
  final ar = AppLocalizationsAr();

  test('a doctor count uses the form the number asks for', () {
    expect(ar.clinicDoctorsCount(1), 'طبيب واحد');
    expect(ar.clinicDoctorsCount(2), 'طبيبان');
    expect(ar.clinicDoctorsCount(3), '٣ أطباء');
    expect(ar.clinicDoctorsCount(11), '١١ طبيبًا');
    expect(ar.clinicDoctorsCount(0), 'لا أطباء');
  });

  test('one active booking is a booking, not "1 bookings"', () {
    expect(
      ar.activeBookingsCounter(1, 6),
      startsWith('حجوزاتك النشطة: حجز واحد من'),
    );
    expect(
      ar.activeBookingsCounter(2, 6),
      startsWith('حجوزاتك النشطة: حجزان من'),
    );
    expect(
      ar.activeBookingsCounter(4, 6),
      startsWith('حجوزاتك النشطة: ٤ حجوزات من'),
    );
  });

  test('one minute of waiting is one minute', () {
    expect(ar.errRateLimitedWait(1), contains('دقيقة واحدة'));
    expect(ar.errRateLimitedWait(2), contains('دقيقتين'));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_ar.dart';
import 'package:moonlight/core/l10n/generated/app_localizations_en.dart';

/// The app's text rule: Arabic is MSA with a full stop, not the Egyptian the
/// chat uses. The success message and the consent line are the two the owner
/// reads on the «سجّل عيادتك» form.
void main() {
  final ar = AppLocalizationsAr();
  final en = AppLocalizationsEn();

  test('the success message is MSA', () {
    expect(
      ar.clinicSignupSuccess,
      'استلمنا طلبك. سنتواصل معك على رقمك بعد المراجعة.',
    );
    expect(
      en.clinicSignupSuccess,
      'We received your request. We will contact you on your number after the review.',
    );
  });

  test('the form carries the consent line in both languages', () {
    expect(
      ar.clinicSignupConsent,
      'بإرسال الطلب أنت توافق على سياسة الخصوصية.',
    );
    expect(
      en.clinicSignupConsent,
      'By sending the request you agree to the privacy policy.',
    );
    expect(ar.clinicSignupPrivacy, 'سياسة الخصوصية');
    expect(en.clinicSignupPrivacy, 'Privacy policy');
  });
}

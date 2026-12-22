import '../format/phone_format.dart';
import 'brand.g.dart';

/// The placeholder the config ships with until a real number is set.
const _placeholderSupportPhone = '+201000000000';

/// True once clinic.config.json carries a real support number.
bool get hasSupportPhone {
  final phone = Brand.supportPhone.trim();
  return phone.isNotEmpty && phone != _placeholderSupportPhone;
}

/// The support number the way the website prints it: `+20 101 981 6854`.
/// The dialer keeps the raw digits; this is for text a patient reads.
String get supportPhoneDisplay => formatSupportPhone(Brand.supportPhone);

/// Groups an Egyptian mobile as `+20 101 981 6854`. Anything else comes back
/// trimmed and unchanged: a Saudi number like `+966501234567` must not be
/// regrouped into `+96 650 123 4567`, and a clinic that sets a landline must
/// never read wrong.
///
/// The rule lives in [formatEgyptPhone], because the patient's own number on
/// the settings page is grouped the same way.
String formatSupportPhone(String raw) => formatEgyptPhone(raw);

import 'brand.g.dart';

/// The placeholder the config ships with until a real number is set.
const _placeholderSupportPhone = '+201000000000';

/// True once clinic.config.json carries a real support number.
bool get hasSupportPhone {
  final phone = Brand.supportPhone.trim();
  return phone.isNotEmpty && phone != _placeholderSupportPhone;
}

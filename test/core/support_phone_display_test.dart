import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/support_phone.dart';

void main() {
  test('the support number reads the way the website prints it', () {
    expect(formatSupportPhone('+201019816854'), '+20 101 981 6854');
  });

  test('a number in another shape is left alone', () {
    // A clinic that sets a landline or a shorter number must not be regrouped
    // into something that reads wrong.
    expect(formatSupportPhone('+20227000000'), '+20227000000');
    // A Saudi mobile is 12 digits after the plus too, and must not be
    // regrouped into a shape that reads wrong.
    expect(formatSupportPhone('+966501234567'), '+966501234567');
    expect(formatSupportPhone('  +201019816854  '), '+20 101 981 6854');
    expect(formatSupportPhone(''), '');
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/format/phone_format.dart';

/// The patient's own number is grouped the same way the support number is, and
/// stays in reading order inside an Arabic row.
void main() {
  test('an Egyptian mobile is grouped the way people read it', () {
    expect(formatEgyptPhone('+201019816854'), '+20 101 981 6854');
    expect(formatEgyptPhone('  +201012345678 '), '+20 101 234 5678');
  });

  test('anything that is not an Egyptian mobile is left alone', () {
    // A Saudi mobile must not become +96 650 123 4567.
    expect(formatEgyptPhone('+966501234567'), '+966501234567');
    // A Cairo landline keeps its own shape.
    expect(formatEgyptPhone('+20227000000'), '+20227000000');
    expect(formatEgyptPhone(''), '');
  });

  test('isolateLtr keeps the number in its own direction', () {
    expect(isolateLtr('+20 101 981 6854'), '\u2066+20 101 981 6854\u2069');
  });
}

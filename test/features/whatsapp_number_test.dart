import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/support_phone.dart';
import 'package:moonlight/features/clinic/presentation/clinic_screen.dart';

void main() {
  test('only Egyptian mobiles get a WhatsApp number', () {
    expect(whatsappNumber('+20 101 981 6854'), '201019816854');
    expect(whatsappNumber('01019816854'), '201019816854');
    expect(whatsappNumber('0020 122 345 6789'), '201223456789');
    expect(whatsappNumber('+20 2 2345 6789'), '');
    expect(whatsappNumber('0223456789'), '');
    expect(whatsappNumber('+966 50 123 4567'), '');
    expect(whatsappNumber(''), '');
  });
  test('a real support number is configured', () {
    expect(hasSupportPhone, isTrue);
  });
}

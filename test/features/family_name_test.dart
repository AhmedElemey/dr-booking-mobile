import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/family/domain/family_member.dart';

void main() {
  test('a name made of digits is a number, not a name', () {
    expect(nameIsOnlyDigits('12345'), isTrue);
    expect(nameIsOnlyDigits(' 12345 '), isTrue);
    expect(nameIsOnlyDigits('010-1234'), isTrue);
    // Arabic-Indic digits are what an Arabic keyboard types.
    expect(nameIsOnlyDigits('١٢٣٤٥'), isTrue);
  });

  test('one letter makes it a name', () {
    expect(nameIsOnlyDigits('نور عبد الرحمن'), isFalse);
    expect(nameIsOnlyDigits('Ahmed 2'), isFalse);
    expect(nameIsOnlyDigits('٢ يوسف'), isFalse);
    expect(nameIsOnlyDigits(''), isFalse);
    expect(nameIsOnlyDigits('   '), isFalse);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/search/domain/specialty.dart';
import 'package:moonlight/features/search/presentation/search_providers.dart';

Specialty _specialty(String id, String name) => Specialty(id: id, name: name);

void main() {
  group('specialty suggestions in Arabic', () {
    final specialties = [
      _specialty('1', 'الأسنان'),
      _specialty('2', 'الجلدية'),
      _specialty('3', 'جراحة جلدية'),
      _specialty('4', 'باطنة'),
      _specialty('5', 'أطفال'),
      _specialty('6', 'نساء وتوليد'),
      _specialty('7', 'أنف وأذن'),
      _specialty('8', 'عظام'),
      _specialty('9', 'قلب وأوعية'),
      _specialty('10', 'مسالك'),
    ];

    test('a name that starts with the typed text comes before one that only '
        'contains it, ignoring the definite article', () {
      // «جلد» puts «الجلدية» first: the «ال» on the name is not part of the
      // comparison, so the name starts with what was typed.
      final ranked = rankSpecialtySuggestions(specialties, 'جلد');
      expect(ranked.map((s) => s.name).toList(), ['الجلدية', 'جراحة جلدية']);
    });

    test('typing the article as well finds the same specialty first', () {
      final ranked = rankSpecialtySuggestions(specialties, 'الجلد');
      expect(ranked.first.name, 'الجلدية');
    });

    test('at most five specialties are suggested', () {
      final ranked = rankSpecialtySuggestions(specialties, 'ا');
      expect(ranked.length, 5);
    });

    test('an empty text suggests nothing', () {
      expect(rankSpecialtySuggestions(specialties, '   '), isEmpty);
    });
  });

  group('specialty suggestions in English', () {
    final specialties = [
      _specialty('1', 'Dermatology'),
      _specialty('2', 'Pediatric dermatology'),
      _specialty('3', 'Internal medicine'),
      _specialty('4', 'Dentistry'),
      _specialty('5', 'Pediatrics'),
      _specialty('6', 'Orthopedics'),
    ];

    test('a name that starts with the typed text comes before one that only '
        'contains it', () {
      final ranked = rankSpecialtySuggestions(specialties, 'derm');
      expect(ranked.map((s) => s.name).toList(), [
        'Dermatology',
        'Pediatric dermatology',
      ]);
    });

    test('the comparison ignores case', () {
      final ranked = rankSpecialtySuggestions(specialties, 'DERM');
      expect(ranked.first.name, 'Dermatology');
    });

    test('names that only contain the text keep the order they came in', () {
      final ranked = rankSpecialtySuggestions(specialties, 'ology');
      expect(ranked.map((s) => s.name).toList(), [
        'Dermatology',
        'Pediatric dermatology',
      ]);
    });

    test('at most five specialties are suggested', () {
      final ranked = rankSpecialtySuggestions(specialties, 'e');
      expect(ranked.length, 5);
    });

    test('a text that matches nothing suggests nothing', () {
      expect(rankSpecialtySuggestions(specialties, 'zzz'), isEmpty);
    });
  });
}

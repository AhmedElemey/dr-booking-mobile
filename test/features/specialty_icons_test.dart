import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/search/presentation/specialty_icons.dart';

void main() {
  const cardiology = 'a1000000-0000-0000-0000-000000000108';
  const unknown = 'a1000000-0000-0000-0000-000000009999';

  test('a specialty the map knows gets its own icon', () {
    expect(specialtyIcon(cardiology), Icons.monitor_heart);
    expect(hasSpecialtyIcon(cardiology), isTrue);
  });

  test('a specialty added later gets the generic icon', () {
    expect(specialtyIcon(unknown), fallbackSpecialtyIcon);
    expect(hasSpecialtyIcon(unknown), isFalse);
  });

  test('the six dental branches share one icon', () {
    final dental = <String>[
      for (var i = 1; i <= 6; i++)
        'a1000000-0000-0000-0000-00000000000$i',
    ];
    final icons = dental.map(specialtyIcon).toSet();
    expect(icons, {Icons.medical_services_outlined});
  });
}

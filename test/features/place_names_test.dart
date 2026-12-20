import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/profile/domain/place.dart';

/// A clinic carries its city as text (`Mansoura`); the app has to name it in the patient's
/// language from the platform's place list, not from a map beside the code that only knew Cairo.
void main() {
  final names = PlaceNames.from([
    const PlaceGovernorate(
      id: 'g-dakahlia',
      nameAr: 'الدقهلية',
      nameEn: 'Dakahlia',
      cities: [
        PlaceCity(id: 'c-mansoura', nameAr: 'المنصورة', nameEn: 'Mansoura'),
        PlaceCity(id: 'c-mit-ghamr', nameAr: 'ميت غمر', nameEn: 'Mit Ghamr'),
      ],
    ),
    const PlaceGovernorate(
      id: 'g-cairo',
      nameAr: 'القاهرة',
      nameEn: 'Cairo',
      cities: [PlaceCity(id: 'c-cairo', nameAr: 'القاهرة', nameEn: 'Cairo')],
    ),
  ]);

  test('names a city the app never shipped a label for', () {
    expect(names.label('Mansoura', english: false), 'المنصورة');
    expect(names.label('Mit Ghamr', english: false), 'ميت غمر');
    expect(names.label('mansoura', english: true), 'Mansoura');
  });

  test('names a governorate by its stored text, in either language', () {
    expect(names.label('Dakahlia', english: false), 'الدقهلية');
    expect(names.label('القاهرة', english: true), 'Cairo');
  });

  test(
    'a value the place list does not know stays for the caller to handle',
    () {
      expect(names.label('Nowhere', english: false), isNull);
    },
  );
}

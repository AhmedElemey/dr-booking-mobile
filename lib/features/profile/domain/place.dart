/// One city or markaz of the platform's place list (`GET /places`): the app shows the name in the
/// patient's language, and the id is what the profile saves and what the search orders by.
class PlaceCity {
  const PlaceCity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  final String id;
  final String nameAr;
  final String nameEn;

  String label({required bool english}) => english ? nameEn : nameAr;

  factory PlaceCity.fromJson(Map<String, dynamic> json) => PlaceCity(
    id: json['id'] as String,
    nameAr: (json['nameAr'] as String?) ?? '',
    nameEn: (json['nameEn'] as String?) ?? '',
  );
}

/// A governorate of Egypt with the cities and markaz inside it.
class PlaceGovernorate {
  const PlaceGovernorate({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.cities,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final List<PlaceCity> cities;

  String label({required bool english}) => english ? nameEn : nameAr;

  /// The governorate a clinic's `region` text names, so the old text filters can show its Arabic name.
  bool matchesRegion(String region) =>
      region.trim().toLowerCase() == nameEn.trim().toLowerCase() ||
      region.trim() == nameAr.trim();

  factory PlaceGovernorate.fromJson(Map<String, dynamic> json) =>
      PlaceGovernorate(
        id: json['id'] as String,
        nameAr: (json['nameAr'] as String?) ?? '',
        nameEn: (json['nameEn'] as String?) ?? '',
        cities: [
          for (final city in (json['cities'] as List<dynamic>? ?? const []))
            PlaceCity.fromJson(city as Map<String, dynamic>),
        ],
      );
}

/// The platform's place list as name lookups: the search filters on the clinic's own text
/// (`Cairo`), while the patient reads the name in their language. A value the list does not know
/// stays as it is, so a clinic whose text was typed by hand still shows something.
class PlaceNames {
  const PlaceNames(this._governorates, this._cities);

  factory PlaceNames.from(List<PlaceGovernorate> governorates) {
    final byGovernorate = <String, PlaceGovernorate>{};
    final byCity = <String, PlaceCity>{};
    for (final governorate in governorates) {
      for (final key in _keys(governorate.nameAr, governorate.nameEn)) {
        byGovernorate.putIfAbsent(key, () => governorate);
      }
      for (final city in governorate.cities) {
        for (final key in _keys(city.nameAr, city.nameEn)) {
          byCity.putIfAbsent(key, () => city);
        }
      }
    }
    return PlaceNames(byGovernorate, byCity);
  }

  static const empty = PlaceNames({}, {});

  final Map<String, PlaceGovernorate> _governorates;
  final Map<String, PlaceCity> _cities;

  static Iterable<String> _keys(String nameAr, String nameEn) => [
    nameAr.trim().toLowerCase(),
    nameEn.trim().toLowerCase(),
  ].where((key) => key.isNotEmpty);

  PlaceGovernorate? governorate(String value) =>
      _governorates[value.trim().toLowerCase()];

  PlaceCity? city(String value) => _cities[value.trim().toLowerCase()];

  /// The name of a governorate or a city as the patient reads it, or null when the platform's
  /// list does not know the value.
  String? label(String value, {required bool english}) =>
      governorate(value)?.label(english: english) ??
      city(value)?.label(english: english);
}

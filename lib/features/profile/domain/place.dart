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

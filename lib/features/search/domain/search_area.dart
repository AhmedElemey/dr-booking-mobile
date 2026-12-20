/// One governorate the search can filter by, with the areas (cities and markaz) inside it that
/// have a visible doctor.
///
/// [value] is the clinic's own `region` text, which is what the API filters on; the labels come
/// from the platform's place list, so they read in the patient's language instead of the English
/// text the clinic carries.
class SearchArea {
  const SearchArea({
    required this.value,
    required this.labelAr,
    required this.labelEn,
    required this.cities,
  });

  final String value;
  final String labelAr;
  final String labelEn;
  final List<SearchAreaCity> cities;

  String label({required bool english}) => english ? labelEn : labelAr;
}

/// One city or markaz inside [SearchArea], with the clinic's own `city` text as [value].
class SearchAreaCity {
  const SearchAreaCity({
    required this.value,
    required this.labelAr,
    required this.labelEn,
  });

  final String value;
  final String labelAr;
  final String labelEn;

  String label({required bool english}) => english ? labelEn : labelAr;
}

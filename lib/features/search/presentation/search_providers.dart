import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../doctor/domain/doctor.dart';
import '../../profile/data/places_repository.dart';
import '../../profile/domain/place.dart';
import '../data/search_repository.dart';
import '../domain/doctor_query.dart';
import '../domain/search_area.dart';
import '../domain/search_suggestion.dart';
import '../domain/specialty.dart';

// Catalog names are localized by the server, so these reload on language change.
final specialtiesProvider = FutureProvider.autoDispose<List<Specialty>>((ref) {
  ref.watch(localeProvider);
  return ref.watch(searchRepositoryProvider).specialties().unwrap();
});

final citiesProvider = FutureProvider.autoDispose<List<String>>((ref) {
  ref.watch(localeProvider);
  return ref.watch(searchRepositoryProvider).cities().unwrap();
});

final regionsProvider = FutureProvider.autoDispose<List<String>>((ref) {
  ref.watch(localeProvider);
  return ref.watch(searchRepositoryProvider).regions().unwrap();
});

String _placeKey(String value) => value.trim().toLowerCase();

/// The governorates and the areas inside them the search offers: the platform's place list
/// (`GET /places`), so every governorate of the country is a choice, plus any governorate or town a
/// clinic typed by hand that the list does not know. Each entry keeps the English name a clinic
/// carries as its [SearchArea.value], which is what the API filters on, and shows the name the
/// patient reads in their language.
final searchAreasProvider = FutureProvider.autoDispose<List<SearchArea>>((
  ref,
) async {
  ref.watch(localeProvider);
  // One round trip, not three in a row: the three lists are independent and the picker should
  // open as fast as the slowest of them.
  final (places, regions, cities) = await (
    ref.watch(placesProvider.future),
    ref.watch(regionsProvider.future),
    ref.watch(citiesProvider.future),
  ).wait;
  final names = PlaceNames.from(places);
  final seen = <String>{};
  return [
    for (final governorate in places)
      if (governorate.nameEn.trim().isNotEmpty &&
          seen.add(_placeKey(governorate.nameEn)))
        _placeArea(governorate, cities),
    // A governorate a clinic typed that the place list does not carry: its own text still filters.
    for (final region in regions)
      if (region.trim().isNotEmpty &&
          names.governorate(region) == null &&
          seen.add(_placeKey(region)))
        _clinicArea(region.trim(), cities),
  ];
});

/// A governorate of the place list with every town inside it, plus a town a clinic typed that the
/// list does not carry (its own text is all we can show, and it still filters).
SearchArea _placeArea(PlaceGovernorate governorate, List<String> clinicCities) {
  final known = {
    for (final city in governorate.cities) _placeKey(city.nameEn),
    for (final city in governorate.cities) _placeKey(city.nameAr),
  };
  return SearchArea(
    value: governorate.nameEn,
    labelAr: governorate.nameAr,
    labelEn: governorate.nameEn,
    cities: [
      for (final city in governorate.cities)
        if (city.nameEn.trim().isNotEmpty)
          SearchAreaCity(
            value: city.nameEn,
            labelAr: city.nameAr,
            labelEn: city.nameEn,
          ),
      for (final city in clinicCities)
        if (city.trim().isNotEmpty && !known.contains(_placeKey(city)))
          SearchAreaCity(
            value: city.trim(),
            labelAr: city.trim(),
            labelEn: city.trim(),
          ),
    ],
  );
}

/// A governorate only a clinic names, outside the place list: the clinic's own towns, in its text.
SearchArea _clinicArea(String region, List<String> clinicCities) => SearchArea(
  value: region,
  labelAr: region,
  labelEn: region,
  cities: [
    for (final city in clinicCities)
      if (city.trim().isNotEmpty)
        SearchAreaCity(
          value: city.trim(),
          labelAr: city.trim(),
          labelEn: city.trim(),
        ),
  ],
);

/// What the home search box offers while the patient types: the doctors the server matches on the
/// typed text (the same search the results screen runs, on the doctor's name, the clinic's name and
/// the specialty's) and the platform's specialties whose name contains it. Nothing is kept in the
/// app: a text that matches nothing offers nothing, and the rows follow the answer.
final searchSuggestionsProvider = FutureProvider.autoDispose
    .family<List<SearchSuggestion>, String>((ref, text) async {
      final typed = text.trim();
      if (typed.length < 2) return const [];
      ref.watch(localeProvider);
      final specialties = await ref.watch(specialtiesProvider.future);
      final found = await ref
          .watch(searchRepositoryProvider)
          .doctors(DoctorQuery(text: typed))
          .unwrap();
      return [
        for (final specialty in rankSpecialtySuggestions(specialties, typed))
          SearchSuggestion.specialty(specialty),
        for (final doctor in found.items.take(5))
          SearchSuggestion.doctor(doctor),
      ];
    });

/// The Arabic definite article, dropped before a comparison so «جلد» finds «الجلدية». Both the
/// typed text and the name go through this, so «الجلد» and «جلد» behave the same.
String _withoutArticle(String value) {
  final lower = value.trim().toLowerCase();
  return lower.startsWith('ال') && lower.length > 2
      ? lower.substring(2)
      : lower;
}

/// The specialties to suggest for [typed]: those whose name starts with it first (a leading «ال»
/// ignored on either side), then those that only contain it, keeping the server's order inside each
/// group, and at most [limit] in all. An empty text suggests nothing.
List<Specialty> rankSpecialtySuggestions(
  List<Specialty> specialties,
  String typed, {
  int limit = 5,
}) {
  final needle = _withoutArticle(typed);
  if (needle.isEmpty) return const [];
  final starts = <Specialty>[];
  final contains = <Specialty>[];
  for (final specialty in specialties) {
    final name = _withoutArticle(specialty.name);
    if (name.startsWith(needle)) {
      starts.add(specialty);
    } else if (name.contains(needle)) {
      contains.add(specialty);
    }
  }
  return [...starts, ...contains].take(limit).toList();
}

class DoctorListNotifier extends PagedNotifier<Doctor> {
  DoctorListNotifier(this.query);

  final DoctorQuery query;

  @override
  void watchInputs() => ref.watch(localeProvider);

  @override
  ApiResult<Paged<Doctor>> fetchPage(int page) {
    // The patient's own area comes first, taken from their profile rather than from the filter:
    // the filters decide which clinics are in the list, this only decides the order.
    final user = ref.read(authControllerProvider).value;
    final withArea = query.copyWith(
      nearGovernorateId: () => user?.governorateId,
      nearCityId: () => user?.cityId,
    );
    return ref.read(searchRepositoryProvider).doctors(withArea, page: page);
  }
}

final doctorListProvider = AsyncNotifierProvider.autoDispose
    .family<DoctorListNotifier, PagedState<Doctor>, DoctorQuery>(
      DoctorListNotifier.new,
    );

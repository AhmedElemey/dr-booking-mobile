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

/// The governorates and the areas inside them the search offers: the platform's place list joined
/// with the clinics that have a visible doctor, so every pick returns doctors and every name reads
/// in the patient's language. A governorate or a town the place list does not know keeps its own
/// text, so a clinic whose area was typed by hand never disappears from the filter.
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
  final citiesWithDoctors = {for (final city in cities) _placeKey(city)};
  final seen = <String>{};
  return [
    for (final region in regions)
      if (region.trim().isNotEmpty && seen.add(_placeKey(region)))
        _area(region.trim(), names, cities, citiesWithDoctors),
  ];
});

SearchArea _area(
  String region,
  PlaceNames names,
  List<String> cities,
  Set<String> citiesWithDoctors,
) {
  final governorate = names.governorate(region);
  final areaCities = <SearchAreaCity>[
    for (final city in governorate?.cities ?? const <PlaceCity>[])
      if (citiesWithDoctors.contains(_placeKey(city.nameEn)) ||
          citiesWithDoctors.contains(_placeKey(city.nameAr)))
        SearchAreaCity(
          value: city.nameEn,
          labelAr: city.nameAr,
          labelEn: city.nameEn,
        ),
  ];
  // A town the place list does not carry: its own text is all we can show, and it still filters.
  for (final city in cities) {
    if (areaCities.any((known) => _placeKey(known.value) == _placeKey(city))) {
      continue;
    }
    if (governorate != null) continue;
    areaCities.add(SearchAreaCity(value: city, labelAr: city, labelEn: city));
  }
  return SearchArea(
    value: region,
    labelAr: governorate?.nameAr ?? region,
    labelEn: governorate?.nameEn ?? region,
    cities: areaCities,
  );
}

/// What the home search box offers while the patient types: the doctors the server matches on the
/// typed text (the same search the results screen runs, on the doctor's name, the clinic's name and
/// the specialty's) and the platform's specialties whose name contains it. Nothing is kept in the
/// app: a text that matches nothing offers nothing, and the rows follow the answer.
final searchSuggestionsProvider =
    FutureProvider.autoDispose.family<List<SearchSuggestion>, String>((
      ref,
      text,
    ) async {
      final typed = text.trim();
      if (typed.length < 2) return const [];
      ref.watch(localeProvider);
      final specialties = await ref.watch(specialtiesProvider.future);
      final found = await ref
          .watch(searchRepositoryProvider)
          .doctors(DoctorQuery(text: typed))
          .unwrap();
      final lower = typed.toLowerCase();
      return [
        for (final specialty in specialties)
          if (specialty.name.toLowerCase().contains(lower))
            SearchSuggestion.specialty(specialty),
        for (final doctor in found.items.take(5))
          SearchSuggestion.doctor(doctor),
      ];
    });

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

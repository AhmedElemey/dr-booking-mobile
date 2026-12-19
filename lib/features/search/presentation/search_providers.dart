import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../doctor/domain/doctor.dart';
import '../data/search_repository.dart';
import '../domain/doctor_query.dart';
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

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/doctor/data/doctor_repository.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/domain/doctor_slots.dart';
import 'package:moonlight/shared/domain/clinic.dart';

/// The mock doctor with his own prices hidden. The real API leaves the fee and
/// every service price out when a doctor hides his prices, and the booking step
/// keeps its coupon box only in that case, so a test that needs the box wraps
/// the mock this way instead of keeping a second copy of the doctor fixture.
class HiddenPriceDoctors implements DoctorRepository {
  HiddenPriceDoctors(this._inner);

  final DoctorRepository _inner;

  @override
  ApiResult<DoctorSlots> slots(String idOrSlug, {required DateTime from}) =>
      _inner.slots(idOrSlug, from: from);

  @override
  ApiResult<Doctor> doctor(String idOrSlug) async {
    final result = await _inner.doctor(idOrSlug);
    return result.map(
      (d) => Doctor(
        id: d.id,
        slug: d.slug,
        name: d.name,
        photoUrl: d.photoUrl,
        bio: d.bio,
        specialty: d.specialty,
        clinic: d.clinic,
        yearsExperience: d.yearsExperience,
        services: [
          for (final s in d.services)
            ServiceItem(
              id: s.id,
              name: s.name,
              durationMinutes: s.durationMinutes,
            ),
        ],
        offersVideo: d.offersVideo,
        rating: d.rating,
        insuranceProviders: d.insuranceProviders,
      ),
    );
  }
}

/// Puts [HiddenPriceDoctors] in place of the app's doctor repository.
Override hiddenPriceDoctors() => doctorRepositoryProvider.overrideWith(
  (ref) => HiddenPriceDoctors(DoctorRepository(ref.watch(dioProvider))),
);

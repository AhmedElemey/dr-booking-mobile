import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/clinic_time.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';
import '../domain/doctor.dart';
import '../domain/doctor_slots.dart';

class DoctorRepository {
  DoctorRepository(this._dio);

  /// The API accepts at most 14 days per slot query.
  static const slotWindowDays = 14;

  /// How long a slot query may stay unanswered. Dio's `connectTimeout` and
  /// `receiveTimeout` are not enforced by the browser's HTTP adapter, so on the
  /// web a request that never answers would otherwise leave the booking step
  /// spinning forever with nothing to press.
  static const slotsTimeout = Duration(seconds: 20);

  final Dio _dio;

  ApiResult<Doctor> doctor(String idOrSlug) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>('/doctors/$idOrSlug');
    return Doctor.fromJson(response.data!);
  });

  /// Open slots from [from] for the next [slotWindowDays] days. Dates are
  /// clinic-local calendar dates (`yyyy-MM-dd`).
  ApiResult<DoctorSlots> slots(String idOrSlug, {required DateTime from}) =>
      guardApi(() async {
        final to = from.add(const Duration(days: slotWindowDays - 1));
        final response = await _dio
            .get<Map<String, dynamic>>(
              '/doctors/$idOrSlug/slots',
              queryParameters: {
                'from': ClinicTime.apiDate(from),
                'to': ClinicTime.apiDate(to),
              },
            )
            .timeout(
              slotsTimeout,
              // Reads as a connection problem, which is what a request that
              // never answers is from the patient's side.
              onTimeout: () => throw const Failure(code: Failure.network),
            );
        return DoctorSlots.fromJson(
          response.data!,
          windowStart: from,
          windowEnd: to,
        );
      });
}

final doctorRepositoryProvider = Provider<DoctorRepository>(
  (ref) => DoctorRepository(ref.watch(dioProvider)),
);

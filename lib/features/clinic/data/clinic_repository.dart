import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';
import '../domain/clinic_page.dart';

/// The platform's clinics, addressed by slug.
class ClinicRepository {
  ClinicRepository(this._dio);

  final Dio _dio;

  ApiResult<ClinicPage> clinic(String slug) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/clinics/${Uri.encodeComponent(slug)}',
    );
    return ClinicPage.fromJson(response.data!);
  });

  /// A patient's report about a clinic: one reason from the list, plus their own
  /// words when they pick "other". The clinic is never told who reported it, so
  /// the answer says only that the report arrived.
  ApiResult<void> report(
    String slug, {
    required String reason,
    String? details,
  }) => guardApi(() async {
    await _dio.post<void>(
      '/clinics/${Uri.encodeComponent(slug)}/reports',
      data: {
        'reason': reason,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  });
}

final clinicRepositoryProvider = Provider<ClinicRepository>(
  (ref) => ClinicRepository(ref.watch(dioProvider)),
);

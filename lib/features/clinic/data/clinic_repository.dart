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
}

final clinicRepositoryProvider = Provider<ClinicRepository>(
  (ref) => ClinicRepository(ref.watch(dioProvider)),
);

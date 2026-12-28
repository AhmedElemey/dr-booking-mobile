import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';
import '../domain/clinic_signup_request.dart';

/// `POST /clinic-signups`: a doctor asks the platform to open a clinic.
///
/// The answer is the same whatever the phone is, so the form cannot be used to
/// find out whether a number already has an account. Nothing exists until the
/// platform approves the request.
class ClinicSignupRepository {
  ClinicSignupRepository(this._dio);

  final Dio _dio;

  static final _anonymous = Options(extra: {skipAuthKey: true});

  ApiResult<void> send(ClinicSignupRequest request) => guardApi(() async {
    await _dio.post<Map<String, dynamic>>(
      '/clinic-signups',
      data: request.toJson(),
      options: _anonymous,
    );
  });
}

final clinicSignupRepositoryProvider = Provider<ClinicSignupRepository>(
  (ref) => ClinicSignupRepository(ref.watch(dioProvider)),
);

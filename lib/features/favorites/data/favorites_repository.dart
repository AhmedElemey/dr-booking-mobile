import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';
import '../domain/favorite_doctor.dart';

/// The patient's favourite doctors (backend F9.1): the list, saving one, and
/// removing one. Saving twice is one row on the server, and removing one that is
/// not there is still a 204, so neither call needs the client to check first.
class FavoritesRepository {
  FavoritesRepository(this._dio);

  final Dio _dio;

  ApiResult<List<FavoriteDoctor>> list() => guardApi(() async {
    final response = await _dio.get<List<dynamic>>('/me/favorites');
    return (response.data ?? const [])
        .map((row) => FavoriteDoctor.fromJson(row as Map<String, dynamic>))
        .toList();
  });

  ApiResult<void> save(String doctorId) => guardApi(() async {
    await _dio.post<void>('/me/favorites/$doctorId');
  });

  ApiResult<void> remove(String doctorId) => guardApi(() async {
    await _dio.delete<void>('/me/favorites/$doctorId');
  });
}

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(dioProvider)),
);

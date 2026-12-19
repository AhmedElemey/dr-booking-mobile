import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/failure.dart';
import '../domain/place.dart';

/// The platform's place list: the governorates and the cities and markaz inside each one. The
/// profile picks from it and the search orders by it, so both read the same rows the console manages.
class PlacesRepository {
  PlacesRepository(this._dio);

  final Dio _dio;

  ApiResult<List<PlaceGovernorate>> places() => guardApi(() async {
    final response = await _dio.get<List<dynamic>>('/places');
    return [
      for (final governorate in response.data ?? const [])
        PlaceGovernorate.fromJson(governorate as Map<String, dynamic>),
    ];
  });
}

final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => PlacesRepository(ref.watch(dioProvider)),
);

final placesProvider = FutureProvider.autoDispose<List<PlaceGovernorate>>(
  (ref) => ref.watch(placesRepositoryProvider).places().unwrap(),
);

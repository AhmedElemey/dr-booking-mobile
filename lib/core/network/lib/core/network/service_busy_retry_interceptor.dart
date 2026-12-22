import 'package:dio/dio.dart';

/// A database timeout answers `503 SERVICE_BUSY` with a `Retry-After` (#276).
///
/// A read comes back by itself, because asking the patient to pull a list again
/// gains nothing; a write never retries, because a timeout can hide a commit
/// that did land, so the person is told the service is busy and decides.
class ServiceBusyRetryInterceptor extends Interceptor {
  ServiceBusyRetryInterceptor(
    this._dio, {
    this.maxAttempts = 3,
    this.maxWait = const Duration(seconds: 15),
  });

  /// Counts the tries already made, so a retry cannot start another.
  static const _attemptsKey = 'serviceBusyAttempts';

  /// The first read plus the two times it comes back.
  final int maxAttempts;

  /// The longest the app will wait before giving up: above it the person is
  /// better served by the normal failure than by a screen that sits still.
  final Duration maxWait;

  final Dio _dio;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final response = err.response;
    final attempt = (options.extra[_attemptsKey] as int?) ?? 0;
    if (!_isBusyRead(options, response) || attempt + 1 >= maxAttempts) {
      handler.next(err);
      return;
    }
    final wait = _waitFor(response!);
    if (wait > maxWait) {
      handler.next(err);
      return;
    }
    await Future<void>.delayed(wait);
    options.extra[_attemptsKey] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (next) {
      handler.next(next);
    }
  }

  /// Reads only: a POST, PUT, PATCH or DELETE keeps its one try.
  bool _isBusyRead(RequestOptions options, Response<dynamic>? response) {
    if (options.method.toUpperCase() != 'GET') return false;
    if (response?.statusCode != 503) return false;
    final data = response?.data;
    return data is Map && data['code'] == 'SERVICE_BUSY';
  }

  /// What the API asks for, in whole seconds; a missing or unreadable header
  /// waits a second rather than giving up on the first busy answer.
  Duration _waitFor(Response<dynamic> response) {
    final header = response.headers.value('retry-after')?.trim();
    final seconds = header == null ? null : int.tryParse(header);
    return Duration(seconds: seconds ?? 1);
  }
}

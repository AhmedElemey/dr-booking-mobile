import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/network/service_busy_retry_interceptor.dart';

import '../support/fake_adapter.dart';

/// A database timeout: 503 `SERVICE_BUSY` with the wait the API asks for.
ResponseBody busy({int? retryAfterSeconds}) => ResponseBody.fromString(
  jsonEncode({
    'title': 'Service is busy',
    'status': 503,
    'code': 'SERVICE_BUSY',
  }),
  503,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    if (retryAfterSeconds != null) 'retry-after': ['$retryAfterSeconds'],
  },
);

void main() {
  test('a read comes back by itself after a busy answer', () async {
    var calls = 0;
    final adapter = FakeAdapter((_) async {
      calls++;
      return calls == 1
          ? busy(retryAfterSeconds: 0)
          : jsonResponse({'items': <String>[]});
    });
    final dio = testDio(adapter);
    dio.interceptors.add(ServiceBusyRetryInterceptor(dio));

    final response = await dio.get<dynamic>('/doctors');

    expect(calls, 2);
    expect(response.data, {'items': <String>[]});
  });

  test('a write keeps its one try, so the person sends again', () async {
    final adapter = FakeAdapter((_) async => busy(retryAfterSeconds: 0));
    final dio = testDio(adapter);
    dio.interceptors.add(ServiceBusyRetryInterceptor(dio));

    await expectLater(
      dio.post<dynamic>('/appointments', data: {'slotId': 's1'}),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          503,
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'a read gives up when the API asks for longer than the app waits',
    () async {
      final adapter = FakeAdapter((_) async => busy(retryAfterSeconds: 60));
      final dio = testDio(adapter);
      dio.interceptors.add(ServiceBusyRetryInterceptor(dio));

      await expectLater(
        dio.get<dynamic>('/doctors'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'a read stops after its last try and fails as it normally would',
    () async {
      final adapter = FakeAdapter((_) async => busy(retryAfterSeconds: 0));
      final dio = testDio(adapter);
      dio.interceptors.add(ServiceBusyRetryInterceptor(dio));

      await expectLater(
        dio.get<dynamic>('/doctors'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.requests, hasLength(3));
    },
  );
}

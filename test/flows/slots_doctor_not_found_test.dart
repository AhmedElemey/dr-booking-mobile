import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/mock/mock_api_adapter.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

/// Answers the slot query with [onSlots], counting the attempts; every other
/// request goes to the in-app mock so the doctor page and the switches load as
/// usual.
class _SlotsAdapter implements HttpClientAdapter {
  _SlotsAdapter(this._inner, this.onSlots);

  final HttpClientAdapter _inner;
  final Future<ResponseBody> Function(int attempt) onSlots;
  int attempts = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!options.path.endsWith('/slots')) {
      return _inner.fetch(options, requestStream, cancelFuture);
    }
    return onSlots(++attempts);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}

Future<_SlotsAdapter> _openSlots(
  WidgetTester tester,
  Future<ResponseBody> Function(int attempt) onSlots,
) async {
  await pumpMoonlight(tester, phase2: true);
  final dio = containerOf(tester).read(dioProvider);
  final mock = dio.httpClientAdapter as MockApiAdapter;
  final adapter = _SlotsAdapter(mock, onSlots);
  dio.httpClientAdapter = adapter;
  containerOf(tester).read(routerProvider).go('/doctors');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pump();
  return adapter;
}

void main() {
  testWidgets('a doctor that does not exist says so, and is not retried', (
    tester,
  ) async {
    // The slots endpoint answers 404 for a doctor id that is not there.
    final adapter = await _openSlots(
      tester,
      (_) async => ResponseBody.fromString(
        '{"code":"NOT_FOUND"}',
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    // Long enough to cover every retry Riverpod would schedule (about 38 s).
    for (var step = 0; step < 8; step++) {
      await tester.pump(const Duration(seconds: 5));
    }

    // The pane names the missing doctor instead of spinning or asking the
    // patient to retry something that cannot succeed.
    expect(find.text("We couldn't find that doctor."), findsOneWidget);
    expect(find.byKey(const Key('slotsDoctorNotFound')), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.byKey(const Key('slotsError')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.text('No available times right now. Please check again later.'),
      findsNothing,
    );

    // One request, not ten.
    expect(adapter.attempts, 1);
  });
}

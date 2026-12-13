import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/mock/mock_api_adapter.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/shared/widgets/slot_picker.dart';

import '../support/pump_app.dart';

/// Answers the slot query with [onSlots], counting the attempts; every other
/// request goes to the in-app mock so the doctor page and the switches load as
/// usual. [onSlots] returning null passes the call on to the mock (a success).
class _SlotsAdapter implements HttpClientAdapter {
  _SlotsAdapter(this._inner, this.onSlots);

  final HttpClientAdapter _inner;
  final Future<ResponseBody?> Function(int attempt) onSlots;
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
    final answer = await onSlots(++attempts);
    if (answer != null) return answer;
    return _inner.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}

ResponseBody _problem(int status, String code) => ResponseBody.fromString(
  '{"code":"$code"}',
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

/// Opens the booking step of a doctor's page, with the slot query answered by
/// [onSlots].
Future<_SlotsAdapter> _openSlots(
  WidgetTester tester,
  Future<ResponseBody?> Function(int attempt) onSlots,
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

/// The failure, in the pane's own words, with the retry the patient can press.
void _expectFailureOnScreen() {
  expect(find.byKey(const Key('slotsError')), findsOneWidget);
  expect(find.text("Couldn't load the times."), findsOneWidget);
  expect(find.text('Try again'), findsOneWidget);
  // Not a spinner, and not the empty state either.
  expect(find.byType(CircularProgressIndicator), findsNothing);
  expect(
    find.text('No available times right now. Please check again later.'),
    findsNothing,
  );
}

/// Runs out the retries a failure schedules, so the test leaves no timer behind.
Future<void> _drainRetries(WidgetTester tester) async {
  for (var step = 0; step < 14; step++) {
    await tester.pump(const Duration(seconds: 5));
  }
}

void main() {
  testWidgets('a failing slot fetch keeps its message and retry on screen', (
    tester,
  ) async {
    // The server answers 500 after a moment, the way a real one does. Riverpod
    // retries that on its own, and each retry used to blank the pane to a bare
    // spinner, hiding the message and the button.
    await _openSlots(tester, (_) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      return _problem(500, 'INTERNAL_ERROR');
    });

    for (var second = 5; second <= 30; second += 5) {
      await tester.pump(const Duration(seconds: 5));
      _expectFailureOnScreen();
    }
    await _drainRetries(tester);
    _expectFailureOnScreen();
  });

  testWidgets(
    'a slot request that never answers ends in the message and retry',
    (tester) async {
      // Aborted or stalled: nothing ever comes back. Dio's timeouts are not
      // enforced in the browser, so without a bounded wait this spins forever.
      await _openSlots(tester, (attempt) async {
        if (attempt == 1) return Completer<ResponseBody?>().future;
        return _problem(500, 'INTERNAL_ERROR');
      });

      await tester.pump(const Duration(seconds: 5));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Past the bounded wait: the screen says what happened and offers the
      // retry instead of spinning.
      await tester.pump(const Duration(seconds: 16));
      _expectFailureOnScreen();

      await _drainRetries(tester);
      _expectFailureOnScreen();
    },
  );

  testWidgets('Try again fetches the slots and shows them', (tester) async {
    var recovered = false;
    final adapter = await _openSlots(
      tester,
      (_) async => recovered ? null : _problem(500, 'INTERNAL_ERROR'),
    );
    await tester.pump(const Duration(seconds: 1));
    _expectFailureOnScreen();

    recovered = true;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(adapter.attempts, greaterThan(1));
    expect(find.byKey(const Key('slotsError')), findsNothing);
    expect(find.byType(SlotPicker), findsOneWidget);
    await _drainRetries(tester);
  });
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/core/storage/token_store.dart';
import 'package:moonlight/features/auth/data/auth_repository.dart';

import '../support/pump_app.dart';

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;

  @override
  Future<void> save(AuthTokens tokens) async {}

  @override
  Future<void> clear() async {}
}

/// Refuses every code request the way the backend does inside its per-phone
/// minute.
class _LimitedRepo extends AuthRepository {
  _LimitedRepo() : super(Dio(), _NoTokens());

  @override
  ApiResult<void> requestOtp(String phone) async =>
      Either.left(const Failure(code: 'RATE_LIMITED'));
}

/// "Too many attempts" stays on screen after its minute is over, because the
/// only thing that clears it is the next tap. It should go when the number is
/// edited, and when the window it describes has passed.
void main() {
  const message = 'Too many attempts. Please wait a bit and try again.';

  testWidgets('the limit message clears on edit and when its minute is up', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [authRepositoryProvider.overrideWithValue(_LimitedRepo())],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('phoneField')),
      '01000000003',
    );
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.text(message), findsOneWidget);

    // A different number is not the one that was limited.
    await tester.enterText(
      find.byKey(const Key('phoneField')),
      '01000000004',
    );
    await tester.pump();
    expect(find.text(message), findsNothing);

    // Asking again brings it back, and its minute is what ends it.
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.text(message), findsOneWidget);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(find.text(message), findsNothing);
  });
}

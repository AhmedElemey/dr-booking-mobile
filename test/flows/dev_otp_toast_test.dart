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

/// Answers a code request the way the backend does with the dev-only reveal on.
class _RevealingRepo extends AuthRepository {
  _RevealingRepo(this.code) : super(Dio(), _NoTokens());

  final String? code;

  @override
  ApiResult<String?> requestOtp(String phone) async => Either.right(code);
}

void main() {
  testWidgets('the dev-only code is shown when the backend sends it', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [
        authRepositoryProvider.overrideWithValue(_RevealingRepo('123456')),
      ],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('phoneField')), '01000000005');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);

    expect(
      find.text('Login code: 123456 (test mode)'),
      findsOneWidget,
      reason:
          'the code the backend handed back has to be readable on the phone',
    );
  });

  testWidgets('no code is shown when the backend does not send one', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [
        authRepositoryProvider.overrideWithValue(_RevealingRepo(null)),
      ],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('phoneField')), '01000000006');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);

    expect(find.textContaining('Login code:'), findsNothing);
  });
}

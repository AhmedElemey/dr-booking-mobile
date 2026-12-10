import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/push/push_service.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:moonlight/core/storage/token_store.dart';
import 'package:moonlight/features/auth/data/auth_repository.dart';
import 'package:moonlight/features/auth/presentation/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_adapter.dart';
import '../support/fake_push.dart';

/// A patient as `GET /me` returns them.
Map<String, dynamic> patientJson({String fullName = 'Nour Samir'}) => {
  'id': 'user-1',
  'phone': '+201012345678',
  'fullName': fullName,
  'role': 'Patient',
  'preferredLanguage': 'en',
};

const tokens = AuthTokens(accessToken: 'a1', refreshToken: 'r1');

/// Boots the app's auth state the way a cold start does: whatever is on disk is
/// all it has, and the API answers however [handler] says.
Future<ProviderContainer> coldStart(
  FakeHandler handler, {
  AuthTokens? storedTokens = tokens,
  String? cachedProfile,
}) async {
  SharedPreferences.setMockInitialValues({
    'language': 'en',
    'profile_json': ?cachedProfile,
  });
  final prefs = await SharedPreferences.getInstance();
  final store = InMemoryTokenStore(storedTokens);
  final dio = testDio(FakeAdapter(handler));
  final container = ProviderContainer(
    overrides: [
      envProvider.overrideWithValue(Env.dev),
      tokenStoreProvider.overrideWithValue(store),
      localSettingsProvider.overrideWithValue(LocalSettings(prefs)),
      dioProvider.overrideWithValue(dio),
      authRepositoryProvider.overrideWithValue(AuthRepository(dio, store)),
      pushServiceProvider.overrideWithValue(FakePushService()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('the session survives a launch that cannot reach the clinic', () {
    test(
      'a failed /me keeps the patient signed in on the last profile',
      () async {
        final container = await coldStart(
          (_) => jsonResponse({'title': 'unavailable'}, status: 503),
          cachedProfile: jsonEncode(patientJson()),
        );

        final user = await container.read(authControllerProvider.future);

        expect(user, isNotNull, reason: 'a 5xx at launch is not a sign-out');
        expect(user!.id, 'user-1');
        expect(user.fullName, 'Nour Samir');
        // The tokens are still good, so nothing was thrown away.
        expect((await container.read(tokenStoreProvider).read()), isNotNull);
      },
    );

    test('a timeout at launch keeps the patient signed in too', () async {
      final container = await coldStart(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        ),
        cachedProfile: jsonEncode(patientJson(fullName: 'Saved Name')),
      );

      final user = await container.read(authControllerProvider.future);

      expect(user?.fullName, 'Saved Name');
    });

    test('a refused refresh still signs the patient out', () async {
      // The interceptor clears the tokens when the refresh token is refused, so
      // by the time the controller looks they are gone. That is a real sign-out.
      final container = await coldStart(
        (_) => problem('UNAUTHORIZED', 401),
        storedTokens: null,
        cachedProfile: jsonEncode(patientJson()),
      );

      expect(await container.read(authControllerProvider.future), isNull);
    });

    test(
      'a failed /me with nothing cached leaves the patient a guest',
      () async {
        final container = await coldStart(
          (_) => jsonResponse({'title': 'unavailable'}, status: 503),
        );

        expect(await container.read(authControllerProvider.future), isNull);
      },
    );

    test('a good /me stores the profile for the next launch', () async {
      final container = await coldStart(
        (options) => options.path.endsWith('/me')
            ? jsonResponse(patientJson())
            : jsonResponse(<String, dynamic>{}),
      );

      final user = await container.read(authControllerProvider.future);

      expect(user?.id, 'user-1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('profile_json'), isNotNull);
    });

    test('deleting the account forgets the cached profile', () async {
      final container = await coldStart(
        (options) => options.method == 'DELETE'
            ? jsonResponse(null, status: 204)
            : jsonResponse(patientJson()),
      );

      final user = await container.read(authControllerProvider.future);
      expect(user?.id, 'user-1');
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('profile_json'),
        isNotNull,
        reason: 'a good /me caches the profile for the next launch',
      );

      final result = await container
          .read(authControllerProvider.notifier)
          .deleteAccount();

      expect(result.isRight(), isTrue);
      expect(container.read(authControllerProvider).asData?.value, isNull);
      expect(
        prefs.getString('profile_json'),
        isNull,
        reason:
            'a deleted account must not leave its name and phone on the device',
      );
    });
  });
}

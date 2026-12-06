import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:moonlight/features/auth/data/auth_repository.dart';
import 'package:moonlight/features/auth/presentation/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A patient who picked English on the first screen, before signing in, must
/// end up with an English profile: the backend writes push and SMS in the
/// profile language, so an Arabic profile means Arabic messages in an English app.
void main() {
  test('the language picked before sign-in becomes the profile language', () async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final settings = LocalSettings(await SharedPreferences.getInstance());
    final container = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        localSettingsProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(container.dispose);

    final repo = container.read(authRepositoryProvider);
    await repo.verifyOtp('+201012345678', '123456');
    final before = (await repo.me()).toNullable()!;
    expect(before.preferredLanguage, 'ar', reason: 'the mock patient starts as Arabic');

    await container.read(authControllerProvider.notifier).signIn(before);

    final after = (await repo.me()).toNullable()!;
    expect(after.preferredLanguage, 'en');
  });

  test('an Arabic choice is pushed the same way', () async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final settings = LocalSettings(await SharedPreferences.getInstance());
    final container = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        localSettingsProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(container.dispose);

    final repo = container.read(authRepositoryProvider);
    await repo.verifyOtp('+201012345678', '123456');
    final user = (await repo.me()).toNullable()!;
    await repo.updateMe(preferredLanguage: 'en');
    final english = (await repo.me()).toNullable()!;
    expect(english.preferredLanguage, 'en');

    await container.read(authControllerProvider.notifier).signIn(english);

    expect((await repo.me()).toNullable()!.preferredLanguage, 'ar');
  });
}

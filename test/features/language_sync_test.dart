import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:moonlight/features/auth/data/auth_repository.dart';
import 'package:moonlight/features/auth/presentation/auth_controller.dart';
import 'package:moonlight/features/profile/data/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A patient who picks English before signing in must end up with an English
/// profile: the backend writes push and SMS in the profile language, so an
/// Arabic profile means Arabic messages inside an English app.
Future<ProviderContainer> _container(String language) async {
  SharedPreferences.setMockInitialValues({'language': language});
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
  return container;
}

void main() {
  test('an English pick reaches the profile', () async {
    final container = await _container('en');
    final repo = container.read(authRepositoryProvider);
    final user = (await repo.me()).toNullable()!;
    expect(user.preferredLanguage, 'ar');

    await container.read(authControllerProvider.notifier).signIn(user);

    final after = (await repo.me()).toNullable()!;
    expect(after.preferredLanguage, 'en');
  });

  test('an Arabic pick reaches the profile', () async {
    final container = await _container('ar');
    final repo = container.read(authRepositoryProvider);
    final profile = container.read(profileRepositoryProvider);
    await profile.updateMe(preferredLanguage: 'en');
    final user = (await repo.me()).toNullable()!;
    expect(user.preferredLanguage, 'en');

    await container.read(authControllerProvider.notifier).signIn(user);

    final after = (await repo.me()).toNullable()!;
    expect(after.preferredLanguage, 'ar');
  });
}

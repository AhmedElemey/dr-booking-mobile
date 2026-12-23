import 'package:fpdart/fpdart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/auth/domain/app_user.dart';
import 'package:moonlight/features/auth/presentation/auth_controller.dart';
import 'package:moonlight/features/favorites/data/favorites_repository.dart';
import 'package:moonlight/features/favorites/domain/favorite_doctor.dart';
import 'package:moonlight/features/favorites/presentation/favorite_heart.dart';
import 'package:moonlight/features/favorites/presentation/favorites_screen.dart';

import '../support/fixed_features.dart';

/// The repository the screen reads, with no HTTP: the list is what the test says
/// it is, and the calls the screen makes are recorded.
class _FakeFavorites implements FavoritesRepository {
  _FakeFavorites(this.doctors, {this.removeFailure});

  final List<FavoriteDoctor> doctors;

  /// What the server answers to a removal, when the test wants it refused.
  final Failure? removeFailure;
  final List<String> removed = [];
  final List<String> saved = [];
  int listCalls = 0;

  @override
  ApiResult<List<FavoriteDoctor>> list() async {
    listCalls++;
    return Either.right(doctors);
  }

  @override
  ApiResult<void> save(String doctorId) async {
    saved.add(doctorId);
    return Either.right(null);
  }

  @override
  ApiResult<void> remove(String doctorId) async {
    removed.add(doctorId);
    final failure = removeFailure;
    return failure == null ? Either.right(null) : Either.left(failure);
  }
}

/// A session that is already decided: a signed-in patient, or a guest (null).
class _FixedAuth extends AuthController {
  _FixedAuth(this.user);

  final AppUser? user;

  @override
  Future<AppUser?> build() async => user;
}

const _patient = AppUser(
  id: 'patient-1',
  phone: '+201012345678',
  role: 'Patient',
  preferredLanguage: 'en',
  fullName: 'Ahmed',
);

FavoriteDoctor _doctor() => FavoriteDoctor(
  doctorId: 'doc-1',
  name: 'Dr. Mona Hassan',
  savedAt: DateTime.utc(2026, 12, 22, 21, 10),
  slug: 'mona-hassan',
  specialtyName: 'General Dentistry',
  clinicName: 'Nile Smile',
  consultationFeeEgp: 300,
);

Future<void> _pump(
  WidgetTester tester,
  FavoritesRepository repository, {
  required bool switchOn,
  AppUser? user = _patient,
  Widget home = const FavoritesScreen(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        favoritesRepositoryProvider.overrideWithValue(repository),
        authControllerProvider.overrideWith(() => _FixedAuth(user)),
        featuresOverride((d) => d.copyWith(favoriteDoctors: switchOn)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an empty list says what a favourite is, not nothing', (
    tester,
  ) async {
    await _pump(tester, _FakeFavorites([]), switchOn: true);

    expect(find.byKey(const Key('favoritesEmpty')), findsOneWidget);
  });

  testWidgets(
    'a favourite is listed with his clinic, and the heart is filled',
    (tester) async {
      await _pump(tester, _FakeFavorites([_doctor()]), switchOn: true);

      expect(find.text('Dr. Mona Hassan'), findsOneWidget);
      expect(find.textContaining('Nile Smile'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    },
  );

  testWidgets(
    'a saved row keeps its heart when the deployment default is off',
    (tester) async {
      await _pump(tester, _FakeFavorites([_doctor()]), switchOn: false);

      expect(find.text('Dr. Mona Hassan'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    },
  );

  testWidgets(
    'a refused removal shows the server\'s reason, not a generic line',
    (tester) async {
      final repository = _FakeFavorites(
        [_doctor()],
        removeFailure: const Failure(
          code: 'FAVORITES_LIMIT',
          statusCode: 409,
          detail: 'لا يمكن حفظ أكثر من مئة طبيب في المفضلة.',
        ),
      );
      await _pump(tester, repository, switchOn: true);

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();

      expect(
        find.text('لا يمكن حفظ أكثر من مئة طبيب في المفضلة.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('an unreachable server falls back to the generic line', (
    tester,
  ) async {
    final repository = _FakeFavorites([
      _doctor(),
    ], removeFailure: const Failure(code: Failure.network));
    await _pump(tester, repository, switchOn: true);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save that just now. Try again.'),
      findsOneWidget,
    );
  });

  testWidgets('tapping a filled heart removes the doctor', (tester) async {
    final repository = _FakeFavorites([_doctor()]);
    await _pump(tester, repository, switchOn: true);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    expect(repository.removed, ['doc-1']);
  });

  group('the heart on a doctor', () {
    const heart = Scaffold(
      body: FavoriteHeart(doctorId: 'doc-1', enabled: true),
    );

    testWidgets('a guest has none, and the API is not asked for his list', (
      tester,
    ) async {
      final repository = _FakeFavorites([]);
      await _pump(tester, repository, switchOn: true, user: null, home: heart);

      expect(find.byIcon(Icons.favorite_border), findsNothing);
      expect(repository.listCalls, 0);
    });

    testWidgets('a signed-in patient saves the doctor with it', (tester) async {
      final repository = _FakeFavorites([]);
      await _pump(tester, repository, switchOn: true, home: heart);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      expect(repository.saved, ['doc-1']);
    });

    testWidgets('a clinic that has favourites off shows none', (tester) async {
      final repository = _FakeFavorites([]);
      await _pump(
        tester,
        repository,
        switchOn: true,
        home: const Scaffold(
          body: FavoriteHeart(doctorId: 'doc-1', enabled: false),
        ),
      );

      expect(find.byIcon(Icons.favorite_border), findsNothing);
      expect(repository.listCalls, 0);
    });
  });
}

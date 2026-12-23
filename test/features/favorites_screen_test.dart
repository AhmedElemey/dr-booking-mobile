import 'package:fpdart/fpdart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/favorites/data/favorites_repository.dart';
import 'package:moonlight/features/favorites/domain/favorite_doctor.dart';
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

  @override
  ApiResult<List<FavoriteDoctor>> list() async => Either.right(doctors);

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
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        favoritesRepositoryProvider.overrideWithValue(repository),
        featuresOverride((d) => d.copyWith(favoriteDoctors: switchOn)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const FavoritesScreen(),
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

  testWidgets('with the switch off there is no heart at all', (tester) async {
    await _pump(tester, _FakeFavorites([_doctor()]), switchOn: false);

    // The doctor is still listed — the list is the patient's own record — but
    // the button that would answer FEATURE_DISABLED is gone.
    expect(find.text('Dr. Mona Hassan'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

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
}

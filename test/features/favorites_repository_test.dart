import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/favorites/data/favorites_repository.dart';

import '../support/fake_adapter.dart';

const _favorite = {
  'doctorId': 'doc-1',
  'slug': 'mona-hassan',
  'name': 'Dr. Mona Hassan',
  'photoUrl': null,
  'specialtyName': 'General Dentistry',
  'clinicSlug': 'nile-smile',
  'clinicName': 'Nile Smile',
  'consultationFeeEgp': 300,
  'savedAt': '2026-12-22T21:10:00Z',
};

void main() {
  group('FavoritesRepository', () {
    test(
      'lists the patient\'s favourites, newest first as the API sends them',
      () async {
        final adapter = FakeAdapter(
          (o) => o.path == '/me/favorites'
              ? jsonResponse([
                  _favorite,
                  {
                    ..._favorite,
                    'doctorId': 'doc-2',
                    'name': 'Dr. Omar Adel',
                    // A doctor who hides his prices has no fee at all.
                    'consultationFeeEgp': null,
                  },
                ])
              : jsonResponse({}),
        );
        final repo = FavoritesRepository(testDio(adapter));

        final list = (await repo.list()).toNullable()!;

        expect(list, hasLength(2));
        expect(list.first.doctorId, 'doc-1');
        expect(list.first.name, 'Dr. Mona Hassan');
        expect(list.first.clinicName, 'Nile Smile');
        expect(list.first.consultationFeeEgp, 300);
        expect(list.first.savedAt.toUtc(), DateTime.utc(2026, 12, 22, 21, 10));
        expect(list.last.consultationFeeEgp, isNull);
      },
    );

    test('an empty list is an empty list, not a failure', () async {
      final adapter = FakeAdapter((_) => jsonResponse([]));
      final repo = FavoritesRepository(testDio(adapter));

      expect((await repo.list()).toNullable(), isEmpty);
    });

    test(
      'saving posts to the doctor, and removing deletes the same path',
      () async {
        final calls = <String>[];
        final adapter = FakeAdapter((o) {
          calls.add('${o.method} ${o.path}');
          return jsonResponse({});
        });
        final repo = FavoritesRepository(testDio(adapter));

        expect((await repo.save('doc-1')).isRight(), isTrue);
        expect((await repo.remove('doc-1')).isRight(), isTrue);
        expect(calls, [
          'POST /me/favorites/doc-1',
          'DELETE /me/favorites/doc-1',
        ]);
      },
    );

    test('a failure comes back as a failure, not an exception', () async {
      final adapter = FakeAdapter(
        (_) => jsonResponse({'code': 'FEATURE_DISABLED'}, status: 403),
      );
      final repo = FavoritesRepository(testDio(adapter));

      final result = await repo.list();

      expect(result.isLeft(), isTrue);
    });
  });
}

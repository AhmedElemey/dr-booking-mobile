import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:moonlight/features/clinic_config/data/features_repository.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_adapter.dart';

Map<String, Object?> _body(Map<String, bool> features) => {
  'features': features,
  'source': 'console',
  'updatedAt': '2026-11-14T17:00:00Z',
};

Future<LocalSettings> _settings() async {
  SharedPreferences.setMockInitialValues({});
  return LocalSettings(await SharedPreferences.getInstance());
}

void main() {
  const defaults = Brand.defaultFeatures;

  group('a screen about one clinic', () {
    test('takes the clinic answer for what the clinic decides', () {
      // The deployment says reviews and insurance are off; this clinic turned both on.
      final platform = defaults.copyWith(reviews: false, insurance: false);
      final clinic = defaults.copyWith(
        reviews: true,
        insurance: true,
        videoConsultation: true,
      );

      final effective = mergeClinicFeatures(platform, clinic);

      expect(effective.reviews, isTrue);
      expect(effective.insurance, isTrue);
      expect(effective.videoConsultation, isTrue);
    });

    test('the other way round hides what the clinic turned off', () {
      final platform = defaults.copyWith(reviews: true, insurance: true);
      final clinic = defaults.copyWith(reviews: false, insurance: false);

      final effective = mergeClinicFeatures(platform, clinic);

      expect(effective.reviews, isFalse);
      expect(effective.insurance, isFalse);
    });

    test('manualReview is the clinic\'s own switch', () {
      // A clinic that reviews bookings says so itself; the deployment value
      // does not hide it.
      final platform = defaults.copyWith(manualReview: false);
      final clinic = defaults.copyWith(manualReview: true);

      expect(mergeClinicFeatures(platform, clinic).manualReview, isTrue);
      expect(mergeClinicFeatures(clinic, platform).manualReview, isFalse);
    });

    test('the platform keys are not the clinic\'s to change', () {
      // Family accounts, the English language and online payments are platform
      // decisions: a clinic that answers the other way does not move them.
      final platform = defaults.copyWith(
        familyAccounts: true,
        englishLanguage: true,
        onlinePayments: true,
      );
      final clinic = defaults.copyWith(
        familyAccounts: false,
        englishLanguage: false,
        onlinePayments: false,
      );

      final effective = mergeClinicFeatures(platform, clinic);

      expect(effective.familyAccounts, isTrue);
      expect(effective.englishLanguage, isTrue);
      expect(effective.onlinePayments, isTrue);
    });

    test('until the clinic answers, the deployment answer stands', () {
      final platform = defaults.copyWith(reviews: false);
      expect(mergeClinicFeatures(platform, null), platform);
    });

    test(
      'the clinic request names the clinic and throws when it cannot answer',
      () async {
        final adapter = FakeAdapter((_) => jsonResponse(null, status: 500));
        final repo = FeaturesRepository(testDio(adapter), await _settings());

        await expectLater(repo.fetchFor('c-1'), throwsA(anything));
        expect(adapter.requests.single.path, '/features');
        expect(adapter.requests.single.queryParameters['clinicId'], 'c-1');
      },
    );

    test('a clinic answer parses like the deployment answer', () async {
      final adapter = FakeAdapter(
        (_) => jsonResponse(_body({...defaults.toJson(), 'reviews': true})),
      );
      final repo = FeaturesRepository(testDio(adapter), await _settings());

      final clinic = await repo.fetchFor('c-1');

      expect(clinic.reviews, isTrue);
    });
  });
}

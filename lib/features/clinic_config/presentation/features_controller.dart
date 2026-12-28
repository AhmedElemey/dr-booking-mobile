import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clinic_features.dart';
import '../data/features_repository.dart';

/// The feature switches in force right now. Starts from the cached value (or
/// the brand defaults), refreshes from the API at startup and when the app
/// resumes, and keeps the last value if the API cannot be reached.
class FeaturesController extends Notifier<ClinicFeatures> {
  @override
  ClinicFeatures build() {
    final repository = ref.read(featuresRepositoryProvider);
    Future.microtask(refresh);
    return repository.cached();
  }

  Future<void> refresh() async {
    try {
      final fresh = await ref.read(featuresRepositoryProvider).fetch();
      if (ref.mounted) state = fresh;
    } catch (error) {
      // Offline or the API is down: keep the cached/default switches.
      debugPrint('features refresh failed: $error');
    }
  }
}

final featuresProvider = NotifierProvider<FeaturesController, ClinicFeatures>(
  FeaturesController.new,
);

/// The switches of one clinic, asked of that clinic: a doctor, an appointment or
/// a booking belongs to a clinic, and the deployment-wide answer cannot show a
/// clinic's own override (D-QA-2). Screens that show one clinic's data read this
/// instead of [featuresProvider]; the platform keys (family accounts, the English
/// language, online payments) stay on the deployment answer.
final clinicFeaturesProvider = FutureProvider.autoDispose
    .family<ClinicFeatures, String>((ref, clinicId) {
      return ref.watch(featuresRepositoryProvider).fetchFor(clinicId);
    });

/// The switches a screen about one clinic should use: the clinic's own answer for
/// what a clinic can decide (video, insurance, reviews, promotions, the waiting
/// list…), and the deployment's answer for the platform keys, which are not the
/// clinic's to change: family accounts, the English language and online payments.
/// Until the clinic answers, the deployment answer stands, so nothing disappears
/// while the request is in flight.
ClinicFeatures effectiveFeatures(WidgetRef ref, String? clinicId) {
  final platform = ref.watch(featuresProvider);
  if (clinicId == null || clinicId.isEmpty) return platform;
  return mergeClinicFeatures(
    platform,
    ref.watch(clinicFeaturesProvider(clinicId)).value,
  );
}

/// The clinic's answer for what a clinic decides, the deployment's answer for the
/// platform keys, and the deployment answer alone until the clinic has answered.
ClinicFeatures mergeClinicFeatures(
  ClinicFeatures platform,
  ClinicFeatures? clinic,
) {
  if (clinic == null) return platform;
  return clinic.copyWith(
    familyAccounts: platform.familyAccounts,
    englishLanguage: platform.englishLanguage,
    onlinePayments: platform.onlinePayments,
    // «سجّل عيادتك» is the platform's: a clinic cannot switch it off.
    clinicSignup: platform.clinicSignup,
  );
}

/// [effectiveFeatures] for a callback that cannot watch, such as the request built
/// when a booking is confirmed.
ClinicFeatures readEffectiveFeatures(WidgetRef ref, String? clinicId) {
  final platform = ref.read(featuresProvider);
  if (clinicId == null || clinicId.isEmpty) return platform;
  return mergeClinicFeatures(
    platform,
    ref.read(clinicFeaturesProvider(clinicId)).value,
  );
}

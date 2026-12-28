import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/storage/local_settings.dart';
import '../../../core/theme/app_tokens.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/presentation/appointments_providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../clinic_config/presentation/features_controller.dart';

/// Whether the «سجّل عيادتك» banner was closed on this device. Closing it is
/// the visitor's own choice and it stays closed: the banner is an offer, not a
/// notice the app has to repeat.
class ClinicSignupBannerDismissed extends Notifier<bool> {
  @override
  bool build() => ref.read(localSettingsProvider).clinicSignupBannerDismissed;

  Future<void> dismiss() async {
    state = true;
    await ref.read(localSettingsProvider).dismissClinicSignupBanner();
  }
}

final clinicSignupBannerDismissedProvider =
    NotifierProvider<ClinicSignupBannerDismissed, bool>(
      ClinicSignupBannerDismissed.new,
    );

/// Whether the signed-in patient has never booked anything: the banner is for
/// a visitor who is not signed in, or a patient with no booking yet.
final noBookingsYetProvider = FutureProvider.autoDispose<bool>((ref) async {
  final upcoming = await ref.watch(
    appointmentListProvider(AppointmentScope.upcoming).future,
  );
  if (upcoming.items.isNotEmpty) return false;
  final past = await ref.watch(
    appointmentListProvider(AppointmentScope.past).future,
  );
  return past.items.isEmpty;
});

/// «هل أنت طبيب؟ سجّل عيادتك معنا.» on the home screen: shown while the
/// platform's `clinicSignup` switch is on, to a visitor or a patient with no
/// booking yet, until it is closed once. A tap opens the form.
class ClinicSignupBanner extends ConsumerWidget {
  const ClinicSignupBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(featuresProvider).clinicSignup) {
      return const SizedBox.shrink();
    }
    if (ref.watch(clinicSignupBannerDismissedProvider)) {
      return const SizedBox.shrink();
    }
    if (ref.watch(authControllerProvider).value != null) {
      // A signed-in patient sees it only while they have never booked, and the
      // banner stays hidden until that answer arrives so it never flashes.
      if (ref.watch(noBookingsYetProvider).value != true) {
        return const SizedBox.shrink();
      }
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacing.lg),
      child: Material(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          key: const Key('clinicSignupBanner'),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => context.push('/clinic-signup'),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primaryPressed,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.clinicSignupBanner,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryPressed,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('clinicSignupBannerClose'),
                  tooltip: l10n.clinicSignupDismiss,
                  onPressed: () => ref
                      .read(clinicSignupBannerDismissedProvider.notifier)
                      .dismiss(),
                  icon: const Icon(Icons.close, size: 20),
                  color: AppColors.primaryPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

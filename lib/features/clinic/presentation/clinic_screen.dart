import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/env_provider.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/clinic_chip.dart';
import '../../../shared/widgets/error_view.dart';
import '../../booking/presentation/booking_limits.dart';
import '../data/clinic_repository.dart';
import '../domain/clinic_page.dart';

// The clinic's page is server-localized, so it reloads on language change.
final clinicPageProvider = FutureProvider.autoDispose
    .family<ClinicPage, String>((ref, slug) {
      ref.watch(localeProvider);
      return ref.watch(clinicRepositoryProvider).clinic(slug).unwrap();
    });

/// One clinic as a place: its cover and logo, address, region and the doctors
/// who work there. Patients can book at any of them with the same account.
class ClinicScreen extends ConsumerWidget {
  const ClinicScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final page = ref.watch(clinicPageProvider(slug));
    final origin = ref.watch(envProvider).apiBaseUrl;

    return Scaffold(
      body: page.when(
        loading: () => Scaffold(
          appBar: AppBar(title: Text(l10n.clinicLabel)),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          appBar: AppBar(title: Text(l10n.clinicLabel)),
          body: ErrorView(
            error: error,
            onRetry: () => ref.invalidate(clinicPageProvider(slug)),
          ),
        ),
        data: (clinic) {
          final cover = resolveImageUrl(origin, clinic.coverImageUrl);
          final phone = (clinic.phone ?? '').trim();
          final whatsapp = phone.replaceAll(RegExp(r'[^0-9]'), '');
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: cover == null
                        ? Container(color: AppColors.primaryContainer)
                        : Image.network(
                            cover,
                            key: const Key('clinicCover'),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: AppColors.primaryContainer),
                          ),
                  ),
                  PositionedDirectional(
                    top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                    start: AppSpacing.screen,
                    child: _RoundBack(
                      onTap: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: -AppSizes.clinicLogoLarge / 2,
                    start: AppSpacing.screen,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg + 3),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: ClinicLogo(
                          name: clinic.name,
                          logoUrl: clinic.logoUrl,
                          size: AppSizes.clinicLogoLarge,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSizes.clinicLogoLarge / 2 + AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clinic.name,
                      key: const Key('clinicName'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_where(clinic).isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: AppSpacing.xs + 2),
                          Expanded(
                            child: Text(
                              _where(clinic),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ClinicBookingCounter(clinicId: clinic.id),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('callClinic'),
                              onPressed: () =>
                                  launchUrl(Uri(scheme: 'tel', path: phone)),
                              icon: const Icon(Icons.call_outlined),
                              label: Text(l10n.callClinic),
                            ),
                          ),
                          if (whatsapp.isNotEmpty) ...[
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: OutlinedButton.icon(
                                key: const Key('whatsappClinic'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.successSoft,
                                  foregroundColor: AppColors.success,
                                  side: const BorderSide(
                                    color: AppColors.successSoft,
                                  ),
                                ),
                                onPressed: () => launchUrl(
                                  Uri.https('wa.me', '/$whatsapp'),
                                  mode: LaunchMode.externalApplication,
                                ),
                                icon: const Icon(Icons.chat_outlined),
                                label: Text(l10n.whatsappClinic),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.clinicDoctorsTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      key: const Key('clinicDoctors'),
                      onPressed: () => context.push(
                        Uri(
                          path: '/doctors',
                          queryParameters: {'clinic': clinic.slug},
                        ).toString(),
                      ),
                      icon: const Icon(Icons.people_outline),
                      label: Text(l10n.clinicDoctorsTitle),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Address, city and region, without repeating the ones that are empty.
  String _where(ClinicPage clinic) => [
    if ((clinic.address ?? '').isNotEmpty) clinic.address!,
    if ((clinic.city ?? '').isNotEmpty) clinic.city!,
    if ((clinic.region ?? '').isNotEmpty) clinic.region!,
  ].join(' · ');
}

/// A 44x44 back button on the cover: white, bordered, mirrors with direction.
class _RoundBack extends StatelessWidget {
  const _RoundBack({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        key: const Key('clinicBack'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSizes.minTouch,
          child: Icon(
            Icons.arrow_back,
            size: 20,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

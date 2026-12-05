import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env_provider.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../shared/widgets/error_view.dart';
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
      appBar: AppBar(title: Text(l10n.clinicLabel)),
      body: page.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(clinicPageProvider(slug)),
        ),
        data: (clinic) {
          final cover = _image(origin, clinic.coverImageUrl);
          final logo = _image(origin, clinic.logoUrl);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              if (cover != null)
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    cover,
                    key: const Key('clinicCover'),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Container(color: Colors.black12),
                  ),
                ),
              Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (logo != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              logo,
                              key: const Key('clinicLogo'),
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    width: 64,
                                    height: 64,
                                    color: Colors.black12,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            clinic.name,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    if (_where(clinic).isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(width: 6),
                          Expanded(child: Text(_where(clinic))),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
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

  /// The API sends an uploaded logo or cover as a path under its own host; a
  /// full URL is used as it comes.
  String? _image(String origin, String? value) {
    if (value == null || value.isEmpty) return null;
    return value.startsWith('http') ? value : '$origin$value';
  }

  /// Address, city and region, without repeating the ones that are empty.
  String _where(ClinicPage clinic) => [
    if ((clinic.address ?? '').isNotEmpty) clinic.address!,
    if ((clinic.city ?? '').isNotEmpty) clinic.city!,
    if ((clinic.region ?? '').isNotEmpty) clinic.region!,
  ].join(' · ');
}

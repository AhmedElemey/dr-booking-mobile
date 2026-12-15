import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../features/clinic_config/presentation/features_controller.dart';
import '../../features/doctor/domain/doctor.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/format/display_labels.dart';
import 'clinic_chip.dart';
import 'doctor_avatar.dart';
import 'pill.dart';
import 'rating_stars.dart';

class DoctorCard extends ConsumerWidget {
  const DoctorCard({
    super.key,
    required this.doctor,
    required this.onTap,
    this.showClinic = true,
  });

  /// Hidden on the clinic's own page, where the clinic is already the topic.
  final bool showClinic;

  final Doctor doctor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(featuresProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final details = <String>[
      ?doctor.specialty?.name,
      if (doctor.yearsExperience != null)
        l10n.yearsExperience(doctor.yearsExperience!),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(18),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DoctorAvatar(name: doctor.name, photoUrl: doctor.photoUrl),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctor.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (details.isNotEmpty)
                          Text(
                            details.join(' · '),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if ((features.reviews && doctor.rating != null) ||
                            (features.videoConsultation &&
                                doctor.offersVideo)) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (features.reviews && doctor.rating != null)
                                RatingBadge(rating: doctor.rating!),
                              if (features.videoConsultation &&
                                  doctor.offersVideo)
                                Pill(
                                  key: const Key('videoBadge'),
                                  label: l10n.videoBadge,
                                  icon: Icons.videocam_outlined,
                                ),
                            ],
                          ),
                        ],
                        if (showClinic && doctor.clinic != null) ...[
                          const SizedBox(height: 6),
                          ClinicChip(
                            name: doctor.clinic!.name,
                            subtitle: doctor.clinic!.city == null
                                ? null
                                : cityLabel(doctor.clinic!.city!, l10n),
                          ),
                        ],
                        if (doctor.consultationFeeEgp != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            l10n.consultationFee(
                              l10n.priceEgp(doctor.consultationFeeEgp!),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: AppSizes.buttonSecondary,
                width: double.infinity,
                child: FilledButton(
                  key: Key('bookDoctor-${doctor.slug}'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      AppSizes.buttonSecondary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  onPressed: onTap,
                  child: Text(l10n.bookNow),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

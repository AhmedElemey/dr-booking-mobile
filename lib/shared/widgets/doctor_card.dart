import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../features/doctor/domain/doctor.dart';
import '../../features/favorites/presentation/favorite_heart.dart';
import '../../features/profile/presentation/place_labels.dart';
import '../../core/theme/app_tokens.dart';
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
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fee = doctor.consultationFeeEgp;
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
                        // The list mixes doctors from different clinics, so the card follows the
                        // doctor's own answer: the API leaves rating and offersVideo out when that
                        // clinic has the switch off.
                        if (doctor.rating != null ||
                            doctor.offersVideo ||
                            doctor.verified) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (doctor.rating != null)
                                RatingBadge(rating: doctor.rating!),
                              if (doctor.offersVideo)
                                Pill(
                                  key: const Key('videoBadge'),
                                  label: l10n.videoBadge,
                                  icon: Icons.videocam_outlined,
                                ),
                              if (doctor.verified)
                                Pill(
                                  key: const Key('verifiedBadge'),
                                  label: l10n.doctorVerified,
                                  icon: Icons.verified_outlined,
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
                                : placeLabel(
                                    context,
                                    ref,
                                    doctor.clinic!.city!,
                                  ),
                          ),
                        ],
                        // A doctor who hides his prices leaves the fee out, and
                        // the card says where the price is instead of dropping
                        // the line. Only a real amount is printed, never a dash.
                        if (fee != null && fee.isFinite) ...[
                          const SizedBox(height: 10),
                          Text(
                            l10n.consultationFee(l10n.priceEgp(fee)),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 10),
                          Text(
                            l10n.priceAtClinic,
                            key: const Key('doctorPriceAtClinic'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // The patient's heart, when the clinic has favouriteDoctors on.
                  FavoriteHeart(
                    doctorId: doctor.id,
                    enabled: doctor.favoritesEnabled,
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

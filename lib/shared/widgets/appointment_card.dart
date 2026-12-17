import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/clinic_time.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../features/appointments/domain/appointment.dart';
import '../../features/clinic_config/presentation/features_controller.dart';
import '../../features/payments/domain/payment.dart';
import '../../core/theme/app_tokens.dart';
import 'clinic_chip.dart';
import 'doctor_avatar.dart';
import 'pill.dart';
import 'status_chip.dart';

class AppointmentCard extends ConsumerWidget {
  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
  });

  final Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The card shows one appointment, and its clinic answers for the features a clinic decides.
    final features = effectiveFeatures(ref, appointment.clinic.id);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(18),
          child: Row(
            children: [
              DoctorAvatar(
                name: appointment.doctor.name,
                photoUrl: appointment.doctor.photoUrl,
                radius: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.doctor.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ClinicTime.date(appointment.startsAtLocal, locale),
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      ClinicTime.time(appointment.startsAtLocal, locale),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClinicChip(
                      key: const Key('appointmentClinic'),
                      name: appointment.clinic.name,
                    ),
                    if (features.familyAccounts &&
                        appointment.familyMember != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        key: const Key('forPerson'),
                        children: [
                          Icon(
                            Icons.family_restroom_outlined,
                            size: 15,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              l10n.forPersonLabel(appointment.familyMember!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if ((features.videoConsultation && appointment.isVideo) ||
                        (features.onlinePayments &&
                            (appointment.paymentStatus ==
                                    AppointmentPaymentStatus.paid ||
                                appointment.paymentStatus ==
                                    AppointmentPaymentStatus.depositPaid))) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (features.videoConsultation && appointment.isVideo)
                            Pill(
                              key: const Key('videoBadge'),
                              label: l10n.videoBadge,
                              icon: Icons.videocam_outlined,
                            ),
                          if (features.onlinePayments &&
                              appointment.paymentStatus ==
                                  AppointmentPaymentStatus.paid)
                            Pill(
                              label: l10n.payStatusPaid,
                              tone: AppTones.confirmed,
                            ),
                          if (features.onlinePayments &&
                              appointment.paymentStatus ==
                                  AppointmentPaymentStatus.depositPaid)
                            Pill(
                              key: const Key('depositPaidBadge'),
                              label: l10n.payStatusDepositPaid,
                              tone: AppTones.pending,
                            ),
                        ],
                      ),
                    ],
                    // The note the patient wrote when booking, on every card
                    // and whatever the visit's status: a cancelled visit kept
                    // it on its page and lost it here. Two lines at most, so a
                    // long note does not stretch the card.
                    if ((appointment.patientNote ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        key: const Key('appointmentNote'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.notes,
                            size: 15,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              appointment.patientNote!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              // A long status next to the doctor's details squeezes the text
              // column to nothing on a 320dp phone and overflows the card.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 116),
                child: StatusChip(status: appointment.status),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

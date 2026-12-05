import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/appointments/domain/appointment.dart';
import 'pill.dart';

/// The appointment status as a tinted chip; colours come from [AppTones].
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, tone) = switch (status) {
      AppointmentStatus.pending => (l10n.statusPending, AppTones.pending),
      AppointmentStatus.confirmed => (l10n.statusConfirmed, AppTones.confirmed),
      AppointmentStatus.checkedIn => (l10n.statusCheckedIn, AppTones.checkedIn),
      AppointmentStatus.inProgress => (
        l10n.statusInProgress,
        AppTones.inProgress,
      ),
      AppointmentStatus.cancelled => (l10n.statusCancelled, AppTones.cancelled),
      AppointmentStatus.completed => (l10n.statusCompleted, AppTones.completed),
      AppointmentStatus.noShow => (l10n.statusNoShow, AppTones.noShow),
    };
    return Pill(label: label, tone: tone, dot: true);
  }
}

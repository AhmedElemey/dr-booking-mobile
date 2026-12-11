import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/presentation/appointments_providers.dart';
import '../../auth/presentation/auth_controller.dart';

/// How many active bookings the signed-in patient has, read from the upcoming
/// appointments the app already loads. The backend stays the authority and
/// answers a booking over a limit with BOOKING_LIMIT; this only drives the
/// counters and the disabled confirm button.
class BookingCounts {
  const BookingCounts(this.active, {this.serverTotal});

  /// The active appointments the app has loaded, used for the per-clinic count.
  final List<Appointment> active;

  /// Every active booking the server reports, across every page. Null when the caller has no server count, and the
  /// loaded rows are then the best available answer.
  final int? serverTotal;

  int get total => serverTotal ?? active.length;
  int atClinic(String? clinicId) => clinicId == null
      ? 0
      : active.where((a) => a.clinic.id == clinicId).length;
  bool get atTotalLimit => total >= BookingLimits.total;
  bool atClinicLimit(String? clinicId) =>
      atClinic(clinicId) >= BookingLimits.perClinic;
}

/// Null for a guest, or while the list has not loaded.
final bookingCountsProvider = Provider.autoDispose<BookingCounts?>((ref) {
  if (ref.watch(authControllerProvider).value == null) return null;
  final state = ref
      .watch(appointmentListProvider(AppointmentScope.upcoming))
      .value;
  if (state == null) return null;
  return BookingCounts([
    for (final a in state.items)
      if (a.status == AppointmentStatus.pending ||
          a.status == AppointmentStatus.confirmed)
        a,
  ], serverTotal: state.totalCount);
});

/// "Your active bookings: 4 of 6" with a dot per slot of the limit.
class BookingCounter extends StatelessWidget {
  const BookingCounter({
    super.key,
    required this.active,
    required this.max,
    required this.label,
  });

  final int active;
  final int max;
  final String label;

  @override
  Widget build(BuildContext context) {
    final full = active >= max;
    return Row(
      children: [
        for (var i = 0; i < max; i++)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < active
                    ? (full ? AppColors.danger : AppColors.primary)
                    : AppColors.border,
              ),
              child: const SizedBox.square(dimension: 8),
            ),
          ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: full ? AppColors.danger : AppColors.inkSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// The total counter on home and My appointments. Hidden for guests.
class TotalBookingCounter extends ConsumerWidget {
  const TotalBookingCounter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(bookingCountsProvider);
    if (counts == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return BookingCounter(
      key: const Key('totalBookingCounter'),
      active: counts.total,
      max: BookingLimits.total,
      label: l10n.activeBookingsCounter(counts.total, BookingLimits.total),
    );
  }
}

/// The per-clinic counter on the clinic page. Hidden for guests.
class ClinicBookingCounter extends ConsumerWidget {
  const ClinicBookingCounter({super.key, required this.clinicId});

  final String? clinicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(bookingCountsProvider);
    if (counts == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final n = counts.atClinic(clinicId);
    return BookingCounter(
      key: const Key('clinicBookingCounter'),
      active: n,
      max: BookingLimits.perClinic,
      label: l10n.clinicBookingsCounter(n, BookingLimits.perClinic),
    );
  }
}

/// Red notice that says which limit is reached, with a link to My appointments.
class BookingLimitNotice extends StatelessWidget {
  const BookingLimitNotice({super.key, required this.clinicLimit});

  final bool clinicLimit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      key: const Key('bookingLimitNotice'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.dangerLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  clinicLimit
                      ? l10n.limitReachedClinic(BookingLimits.perClinic)
                      : l10n.limitReachedTotal(BookingLimits.total),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('limitGoAppointments'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              padding: EdgeInsets.zero,
              minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
              alignment: AlignmentDirectional.centerStart,
            ),
            onPressed: () => context.go('/appointments'),
            child: Text(l10n.viewMyAppointments),
          ),
        ],
      ),
    );
  }
}

/// Yellow notice on the confirm screen: payment and where the status shows.
/// The wording has to hold for an auto-confirming clinic and for one that
/// reviews each request, so it never promises a wait.
class PendingConfirmationNotice extends StatelessWidget {
  const PendingConfirmationNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('pendingNotice'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warningLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.pendingNotice,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.warningText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

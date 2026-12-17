import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format/clinic_time.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/enum_labels.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/presentation/appointment_extras.dart';
import '../../clinic_config/presentation/features_controller.dart';
import 'booking_providers.dart';
import 'calendar_link.dart';

/// Shown right after `POST /appointments` succeeds; reads local state only.
class BookingSuccessScreen extends ConsumerWidget {
  const BookingSuccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final appointment = ref.watch(lastBookingProvider);
    if (appointment == null) return const Scaffold();
    // The appointment belongs to a clinic, so its clinic answers for the features a clinic decides.
    final features = effectiveFeatures(ref, appointment.clinic.id);
    final isPending = appointment.status == AppointmentStatus.pending;
    // The doctor hides his own prices, so there is no amount to print even
    // though the appointment the API returned carries one.
    final pricesHidden = ref.watch(lastBookingPricesHiddenProvider);

    return PopScope(
      // Booking replaced the stack, so the system back gesture has nothing to
      // pop. Without this the patient stays on the confirmation screen until
      // they scroll down to a button.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/appointments');
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsetsDirectional.all(24),
            children: [
              const SizedBox(height: 24),
              Icon(
                Icons.check_circle,
                size: 88,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                isPending
                    ? l10n.bookingPendingTitle
                    : l10n.bookingConfirmedTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                isPending
                    ? l10n.bookingPendingSubtitle
                    : l10n.bookingConfirmedSubtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.doctor.name,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      _Line(
                        icon: Icons.event,
                        text: ClinicTime.date(
                          appointment.startsAtLocal,
                          locale,
                        ),
                      ),
                      _Line(
                        icon: Icons.schedule,
                        text: ClinicTime.time(
                          appointment.startsAtLocal,
                          locale,
                        ),
                      ),
                      _Line(
                        icon: Icons.local_hospital_outlined,
                        text: appointment.clinic.name,
                      ),
                      if ((appointment.clinic.address ?? '').isNotEmpty)
                        _Line(
                          icon: Icons.place_outlined,
                          text: appointment.clinic.address!,
                        ),
                      if (features.familyAccounts &&
                          appointment.familyMember != null)
                        _Line(
                          icon: Icons.family_restroom_outlined,
                          text: l10n.forPersonLabel(appointment.familyMember!),
                        ),
                      if (features.videoConsultation && appointment.isVideo)
                        _Line(
                          icon: Icons.videocam_outlined,
                          text: l10n.videoVisit,
                        ),
                      if (!features.onlinePayments && !features.promotions)
                        _Line(
                          icon: Icons.payments_outlined,
                          text: l10n.payAtClinic,
                        ),
                    ],
                  ),
                ),
              ),
              if (features.onlinePayments || features.promotions) ...[
                const SizedBox(height: 12),
                if (pricesHidden)
                  const _PriceAtClinicCard()
                else
                  PriceCard(appointment: appointment),
              ],
            ],
          ),
        ),
        // A foreground push shows a banner across the bottom of the screen, so
        // the actions live in the scaffold's bottom bar, where a snackbar cannot
        // cover them.
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  key: const Key('addToCalendar'),
                  onPressed: () => launchUrl(
                    calendarUri(
                      appointment,
                      title: l10n.calendarEventTitle(appointment.doctor.name),
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: Text(l10n.addToCalendar),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('viewAppointments'),
                  onPressed: () => context.go('/appointments'),
                  child: Text(l10n.viewMyAppointments),
                ),
                TextButton(
                  onPressed: () => context.go('/'),
                  child: Text(l10n.backToHome),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Where the price is, for a doctor who hides his own prices: no amount at all.
class _PriceAtClinicCard extends StatelessWidget {
  const _PriceAtClinicCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('priceAtClinic'),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Row(
          children: [
            Icon(Icons.payments_outlined, color: theme.colorScheme.outline),
            const SizedBox(width: 10),
            Expanded(child: Text(l10n.priceAtClinic)),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

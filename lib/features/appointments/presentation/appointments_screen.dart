import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/clinic_time.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../booking/presentation/booking_limits.dart';
import '../../../shared/widgets/appointment_card.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../data/appointments_repository.dart';
import 'appointments_providers.dart';

/// "My appointments": upcoming and past tabs.
class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.appointmentsTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.upcomingTab),
              Tab(text: l10n.pastTab),
            ],
          ),
        ),
        body: const Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                0,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TotalBookingCounter(),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _AppointmentList(scope: AppointmentScope.upcoming),
                  _AppointmentList(scope: AppointmentScope.past),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentList extends ConsumerWidget {
  const _AppointmentList({required this.scope});

  final AppointmentScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = appointmentListProvider(scope);
    return PagedListView(
      value: ref.watch(provider),
      onLoadMore: ref.read(provider.notifier).loadMore,
      onRefresh: () => ref.refresh(provider.future),
      empty: EmptyView(
        icon: Icons.event_available_outlined,
        message: scope == AppointmentScope.upcoming
            ? l10n.noUpcoming
            : l10n.noPast,
        action: scope == AppointmentScope.upcoming
            ? FilledButton.tonal(
                onPressed: () => context.go('/'),
                child: Text(l10n.navSearch),
              )
            : null,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.lg,
      ),
      itemBuilder: (context, appointment) {
        // Grouped by date across all clinics, never by clinic.
        final items = ref.read(provider).value?.items ?? const [];
        final index = items.indexOf(appointment);
        final day = DateUtils.dateOnly(appointment.startsAtLocal);
        final newDay =
            index <= 0 ||
            DateUtils.dateOnly(items[index - 1].startsAtLocal) != day;
        final locale = Localizations.localeOf(context).languageCode;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (newDay)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppSpacing.md,
                  bottom: AppSpacing.sm,
                ),
                child: Text(
                  ClinicTime.date(appointment.startsAtLocal, locale),
                  key: Key('dayHeader-${appointment.id}'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            AppointmentCard(
              appointment: appointment,
              // Coming back to the list re-reads it: the clinic may have
              // cancelled or moved this visit while its detail was open, and a
              // card that still says "Confirmed" is worse than the re-read.
              onTap: () async {
                await context.push('/appointments/${appointment.id}');
                if (context.mounted) {
                  ref.read(appointmentsRevisionProvider.notifier).bump();
                }
              },
            ),
          ],
        );
      },
    );
  }
}

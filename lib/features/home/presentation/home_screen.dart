import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/brand_l10n.dart';
import '../../../core/format/display_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../core/format/clinic_time.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/clinic_chip.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/presentation/appointments_providers.dart';
import '../../booking/presentation/booking_limits.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../promotions/presentation/offers_strip.dart';
import '../../profile/presentation/language_switcher.dart';
import '../../search/presentation/search_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String? _city;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openList({String? specialtyId}) {
    final text = _search.text.trim();
    context.push(
      Uri(
        path: '/doctors',
        queryParameters: {
          'specialtyId': ?specialtyId,
          'city': ?_city,
          if (text.isNotEmpty) 'q': text,
        },
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final specialties = ref.watch(specialtiesProvider);
    final multiBranch = ref.watch(
      featuresProvider.select((f) => f.multiBranch),
    );
    final cities = multiBranch ? ref.watch(citiesProvider) : null;
    ref.listen(localeProvider, (_, _) => setState(() => _city = null));
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppSpacing.screen,
        title: Row(
          children: [
            Container(
              width: AppSizes.iconTile,
              height: AppSizes.iconTile,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.onPrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Text(
                l10n.brandName,
                key: const Key('brandName'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        actions: const [
          LanguageToggleButton(),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.xxxl,
            ),
            children: [
              Text(
                l10n.homeHeadline,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('searchField'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _openList(),
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    vertical: AppSpacing.lg,
                  ),
                  suffixIcon: IconButton(
                    onPressed: _openList,
                    tooltip: l10n.allDoctors,
                    icon: Icon(
                      Icons.arrow_forward,
                      textDirection: Directionality.of(context),
                    ),
                  ),
                ),
              ),
              if (cities != null) ...[
                const SizedBox(height: AppSpacing.md),
                cities.when(
                  loading: () => InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.cityLabel,
                      prefixIcon: const Icon(Icons.place_outlined),
                    ),
                    child: const SizedBox(
                      height: 24,
                      child: Center(
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (items) => items.isEmpty
                      ? const SizedBox.shrink()
                      : DropdownButtonFormField<String?>(
                          key: const Key('cityField'),
                          initialValue: _city,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.cityLabel,
                            prefixIcon: const Icon(Icons.place_outlined),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(l10n.allCities),
                            ),
                            for (final city in items)
                              DropdownMenuItem(
                                value: city,
                                child: Text(cityLabel(city, l10n)),
                              ),
                          ],
                          onChanged: (value) => setState(() => _city = value),
                        ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 92,
                child: specialties.when(
                  loading: () => const LoadingView(),
                  error: (error, _) => ErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(specialtiesProvider),
                  ),
                  data: (items) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (context, _) =>
                        const SizedBox(width: AppSpacing.md),
                    itemBuilder: (context, i) => InkWell(
                      key: Key('specialty-${items[i].id}'),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () => _openList(specialtyId: items[i].id),
                      child: SizedBox(
                        width: 84,
                        child: Column(
                          children: [
                            Container(
                              width: AppSizes.iconTile + 8,
                              height: AppSizes.iconTile + 8,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                              child: Icon(
                                [
                                  Icons.health_and_safety_outlined,
                                  Icons.auto_awesome_outlined,
                                  Icons.child_care_outlined,
                                  Icons.medical_services_outlined,
                                ][i % 4],
                                color: AppColors.primaryPressed,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              items[i].name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                key: const Key('allDoctors'),
                onPressed: _openList,
                icon: const Icon(Icons.groups_outlined),
                label: Text(l10n.allDoctors),
              ),
              const _NextAppointment(),
              const _BookingLimitHint(),
              const OffersStrip(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The next upcoming appointment as a teal hero card; absent for guests and
/// when there is none.
class _NextAppointment extends ConsumerWidget {
  const _NextAppointment();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authControllerProvider).value == null) {
      return const SizedBox.shrink();
    }
    final list = ref.watch(appointmentListProvider(AppointmentScope.upcoming));
    final items = list.value?.items;
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    final a = items.first;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
      child: InkWell(
        key: const Key('nextAppointment'),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: () => context.push('/appointments/${a.id}'),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.nextAppointmentTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                a.doctor.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${ClinicTime.date(a.startsAtLocal, locale)}\n'
                '${ClinicTime.time(a.startsAtLocal, locale)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
                        child: ClinicChip(name: a.clinic.name),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusChip(status: a.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small banner when the patient is one booking away from, or at, a limit.
class _BookingLimitHint extends ConsumerWidget {
  const _BookingLimitHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(bookingCountsProvider);
    if (counts == null || counts.total < BookingLimits.total - 2) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsetsDirectional.only(top: AppSpacing.lg),
      child: TotalBookingCounter(),
    );
  }
}

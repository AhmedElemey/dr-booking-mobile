import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/brand_l10n.dart';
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
import '../../search/domain/specialty.dart';
import '../../search/presentation/search_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String? _specialtyId;
  String? _region;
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
          'specialtyId': ?(specialtyId ?? _specialtyId),
          'region': ?_region,
          if (text.isNotEmpty) 'q': text,
        },
      ).toString(),
    );
  }

  Future<void> _pickSpecialty(List<Specialty> items) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _sheet(
      title: l10n.specialtiesTitle,
      anyLabel: l10n.allSpecialties,
      current: _specialtyId,
      options: [for (final i in items) (i.id, i.name)],
    );
    if (picked == null || !mounted) return;
    setState(() => _specialtyId = picked.isEmpty ? null : picked);
  }

  Future<void> _pickRegion(List<String> regions) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _sheet(
      title: l10n.regionLabel,
      anyLabel: l10n.allRegions,
      current: _region,
      options: [for (final r in regions) (r, r)],
    );
    if (picked == null || !mounted) return;
    setState(() => _region = picked.isEmpty ? null : picked);
  }

  /// A bottom sheet of choices; '' means "any", null means dismissed.
  Future<String?> _sheet({
    required String title,
    required String anyLabel,
    required String? current,
    required List<(String, String)> options,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              title: Text(anyLabel),
              selected: current == null,
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final o in options)
              ListTile(
                key: Key('pick-${o.$1}'),
                title: Text(o.$2),
                selected: current == o.$1,
                onTap: () => Navigator.of(context).pop(o.$1),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The specialty strip is one 48dp tile plus two lines of label. A larger
    // system text size needs more room than the fixed 92, so the strip grows
    // with the text instead of overflowing its box.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final specialtyStrip = 92 + (textScale - 1).clamp(0.0, 1.0) * 40;
    final specialties = ref.watch(specialtiesProvider);
    final multiBranch = ref.watch(
      featuresProvider.select((f) => f.multiBranch),
    );
    // What the two filters currently say, before the layout decides whether
    // they fit side by side.
    final specialtyLabel =
        specialties.value
            ?.where((x) => x.id == _specialtyId)
            .firstOrNull
            ?.name ??
        l10n.allSpecialties;
    final regionLabel = _region ?? l10n.allRegions;
    ref.listen(
      localeProvider,
      (_, _) => setState(() {
        _specialtyId = null;
        _region = null;
      }),
    );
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
              const SizedBox(height: AppSpacing.md),
              // The two filters sit side by side while both labels fit on one
              // line. On a 320dp phone a larger system text size makes
              // «كل التخصصات» and «كل المناطق» wider than half the screen, and
              // side by side both ellipsized to «كل ا...», so the two filters
              // read the same. Stacking gives each one the full width instead.
              LayoutBuilder(
                builder: (context, constraints) {
                  final specialtySelector = _Selector(
                    key: const Key('specialtySelector'),
                    icon: Icons.health_and_safety_outlined,
                    label: specialtyLabel,
                    onTap: () => _pickSpecialty(specialties.value ?? []),
                  );
                  if (!multiBranch) return specialtySelector;
                  final regionSelector = _Selector(
                    key: const Key('regionSelector'),
                    icon: Icons.place_outlined,
                    label: regionLabel,
                    onTap: () =>
                        _pickRegion(ref.read(regionsProvider).value ?? []),
                  );
                  final half = (constraints.maxWidth - AppSpacing.md) / 2;
                  if (_selectorLabelFits(context, specialtyLabel, half) &&
                      _selectorLabelFits(context, regionLabel, half)) {
                    return Row(
                      children: [
                        Expanded(child: specialtySelector),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: regionSelector),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      specialtySelector,
                      const SizedBox(height: AppSpacing.md),
                      regionSelector,
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: specialtyStrip,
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
                            Flexible(
                              child: Text(
                                items[i].name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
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
        // Coming back re-reads the visits: the clinic may have cancelled or
        // moved this one while the patient was on its detail screen.
        onTap: () async {
          await context.push('/appointments/${a.id}');
          if (context.mounted) {
            ref.read(appointmentsRevisionProvider.notifier).bump();
          }
        },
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
    if (counts == null) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsetsDirectional.only(top: AppSpacing.lg),
      child: TotalBookingCounter(),
    );
  }
}

/// The icon, the arrow and the padding a filter selector spends before its
/// label gets any room. The selector draws them and the fit check measures
/// them, so both read the same numbers.
const _selectorIconSize = 20.0;
const _selectorArrowSize = 24.0;

/// Whether [label] fits on one line inside a selector [width] wide, once the
/// icon, the arrow and the padding have taken their share.
bool _selectorLabelFits(BuildContext context, String label, double width) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: Theme.of(context).textTheme.bodyMedium),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final usable =
      width -
      AppSpacing.md * 2 -
      _selectorIconSize -
      AppSpacing.sm -
      _selectorArrowSize;
  return painter.width <= usable;
}

/// A compact picker field: icon, current choice, chevron. Opens a bottom sheet.
class _Selector extends StatelessWidget {
  const _Selector({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.inputBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          height: AppSizes.button,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(icon, size: _selectorIconSize, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: _selectorArrowSize,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/display_labels.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../../insurance/domain/insurance.dart';
import '../../insurance/presentation/insurance_providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/clinic_chip.dart';
import '../../../shared/widgets/doctor_card.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/paged_list_view.dart';
import '../../doctor/domain/doctor.dart';
import '../domain/doctor_query.dart';
import '../domain/search_area.dart';
import '../domain/specialty.dart';
import 'search_providers.dart';

/// Paged search results for the filters chosen on the home screen.
class DoctorListScreen extends ConsumerStatefulWidget {
  const DoctorListScreen({super.key, required this.initialQuery});

  final DoctorQuery initialQuery;

  @override
  ConsumerState<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends ConsumerState<DoctorListScreen> {
  late final TextEditingController _search;
  late DoctorQuery _query;
  bool _clinicsView = false;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _search = TextEditingController(text: _query.text);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The address bar has to name the screen the patient is on, so every change
  /// to the filters or the search text is written back to the URL. Without it a
  /// cleared search stayed in the address bar, and a reload put the search the
  /// patient had just cleared back on the screen.
  void _applyQuery(DoctorQuery next) {
    setState(() => _query = next);
    final params = <String, String>{
      if (next.specialtyId != null) 'specialtyId': next.specialtyId!,
      if (next.city != null) 'city': next.city!,
      if (next.region != null) 'region': next.region!,
      if (next.clinic != null) 'clinic': next.clinic!,
      if (next.insuranceProviderId != null)
        'insuranceProviderId': next.insuranceProviderId!,
      if (next.text != null && next.text!.isNotEmpty) 'q': next.text!,
    };
    context.replace(
      params.isEmpty
          ? '/doctors'
          : Uri(path: '/doctors', queryParameters: params).toString(),
    );
  }

  Future<void> _pickInsurer(List<InsuranceProvider> insurers) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.insuranceFilterTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('insurer-any'),
              title: Text(l10n.allInsurers),
              selected: _query.insuranceProviderId == null,
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final insurer in insurers)
              ListTile(
                key: Key('insurer-${insurer.id}'),
                title: Text(insurer.name),
                selected: _query.insuranceProviderId == insurer.id,
                onTap: () => Navigator.of(context).pop(insurer.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _applyQuery(
      _query.copyWith(
        insuranceProviderId: () => picked.isEmpty ? null : picked,
      ),
    );
  }

  Future<void> _pickSpecialty(List<Specialty> items) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.specialtiesTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final item in items)
              ListTile(
                key: Key('specialtyPick-${item.id}'),
                title: Text(item.name),
                selected: _query.specialtyId == item.id,
                onTap: () => Navigator.of(context).pop(item.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _applyQuery(_query.copyWith(specialtyId: () => picked));
  }

  /// The governorates and the areas inside them, named in the patient's language: both come from
  /// the API (the platform's place list joined with the clinics that have a doctor), so nothing
  /// about them is written into the app.
  Future<void> _pickRegion(List<SearchArea> areas) async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final picked = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.regionLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('region-any'),
              title: Text(l10n.allRegions),
              selected: _query.region == null,
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final area in areas)
              ListTile(
                key: Key('region-${area.value}'),
                title: Text(area.label(english: english)),
                selected: _query.region == area.value,
                onTap: () => Navigator.of(context).pop(area.value),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final region = picked.isEmpty ? null : picked;
    _applyQuery(
      _query.copyWith(
        region: () => region,
        // A town belongs to its governorate: a new one drops the town picked in the old one.
        city: region == _query.region ? null : () => null,
      ),
    );
  }

  Future<void> _pickCity(List<SearchAreaCity> cities) async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final picked = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.cityLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('city-any'),
              title: Text(l10n.allCities),
              selected: _query.city == null,
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final city in cities)
              ListTile(
                key: Key('city-${city.value}'),
                title: Text(city.label(english: english)),
                selected: _query.city == city.value,
                onTap: () => Navigator.of(context).pop(city.value),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _applyQuery(_query.copyWith(city: () => picked.isEmpty ? null : picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(doctorListProvider(_query));
    final notifier = ref.read(doctorListProvider(_query).notifier);
    final specialtyName = ref
        .watch(specialtiesProvider)
        .value
        ?.where((s) => s.id == _query.specialtyId)
        .firstOrNull
        ?.name;
    final insuranceOn = ref.watch(featuresProvider.select((f) => f.insurance));
    final insurers = insuranceOn
        ? ref.watch(insuranceProvidersProvider).value
        : null;
    final insurerName = insurers
        ?.where((i) => i.id == _query.insuranceProviderId)
        .firstOrNull
        ?.name;
    final english = Localizations.localeOf(context).languageCode == 'en';
    final areas = ref.watch(searchAreasProvider).value ?? const <SearchArea>[];
    final selectedArea = areas
        .where((area) => area.value == _query.region)
        .firstOrNull;
    final areaCities = selectedArea?.cities ?? const <SearchAreaCity>[];
    final specialties = ref.watch(specialtiesProvider).value;
    final hasFilters =
        _query.specialtyId != null ||
        _query.city != null ||
        _query.region != null ||
        _query.clinic != null ||
        _query.insuranceProviderId != null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.doctorsTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: TextField(
              key: const Key('listSearchField'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) =>
                  _applyQuery(_query.copyWith(text: () => value)),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.sm,
            ),
            child: SegmentedButton<bool>(
              key: const Key('resultsToggle'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l10n.resultsDoctorsTab),
                  icon: const Icon(Icons.person_outline),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.resultsClinicsTab),
                  icon: const Icon(Icons.apartment_outlined),
                ),
              ],
              selected: {_clinicsView},
              onSelectionChanged: (v) => setState(() => _clinicsView = v.first),
            ),
          ),
          // One fixed row of filter chips, always above the scrolling list.
          SizedBox(
            height: AppSizes.chip + AppSpacing.sm,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              children: [
                if (specialties != null && specialties.isNotEmpty)
                  _FilterChip(
                    key: const Key('specialtyFilter'),
                    icon: Icons.health_and_safety_outlined,
                    label: specialtyName ?? l10n.specialtiesTitle,
                    selected: _query.specialtyId != null,
                    onTap: () => _pickSpecialty(specialties),
                  ),
                if (areas.isNotEmpty)
                  _FilterChip(
                    key: const Key('regionFilter'),
                    icon: Icons.map_outlined,
                    label:
                        selectedArea?.label(english: english) ??
                        _query.region ??
                        l10n.regionLabel,
                    selected: _query.region != null,
                    onTap: () => _pickRegion(areas),
                  ),
                if (areaCities.isNotEmpty)
                  _FilterChip(
                    key: const Key('cityFilter'),
                    icon: Icons.location_city_outlined,
                    label:
                        areaCities
                            .where((city) => city.value == _query.city)
                            .firstOrNull
                            ?.label(english: english) ??
                        l10n.cityLabel,
                    selected: _query.city != null,
                    onTap: () => _pickCity(areaCities),
                  ),
                if (insuranceOn && insurers != null && insurers.isNotEmpty)
                  _FilterChip(
                    key: const Key('insuranceFilter'),
                    icon: Icons.verified_user_outlined,
                    label: insurerName ?? l10n.insuranceFilterTitle,
                    selected: _query.insuranceProviderId != null,
                    onTap: () => _pickInsurer(insurers),
                  ),
              ],
            ),
          ),
          if (hasFilters)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: 8,
                  children: [
                    if (_query.specialtyId != null)
                      InputChip(
                        label: Text(specialtyName ?? l10n.specialtiesTitle),
                        onDeleted: () => _applyQuery(
                          _query.copyWith(specialtyId: () => null),
                        ),
                      ),
                    if (_query.city != null)
                      InputChip(
                        key: const Key('cityChip'),
                        label: Text(
                          areaCities
                                  .where((city) => city.value == _query.city)
                                  .firstOrNull
                                  ?.label(english: english) ??
                              cityLabel(_query.city!, l10n),
                        ),
                        onDeleted: () =>
                            _applyQuery(_query.copyWith(city: () => null)),
                      ),
                    if (_query.region != null)
                      InputChip(
                        key: const Key('regionChip'),
                        label: Text(
                          selectedArea?.label(english: english) ??
                              cityLabel(_query.region!, l10n),
                        ),
                        onDeleted: () => _applyQuery(
                          _query.copyWith(region: () => null, city: () => null),
                        ),
                      ),
                    if (_query.clinic != null)
                      InputChip(
                        key: const Key('clinicChip'),
                        label: Text(l10n.clinicLabel),
                        onDeleted: () =>
                            _applyQuery(_query.copyWith(clinic: () => null)),
                      ),
                    if (_query.insuranceProviderId != null)
                      InputChip(
                        key: const Key('insuranceChip'),
                        label: Text(insurerName ?? l10n.insuranceLabel),
                        onDeleted: () => _applyQuery(
                          _query.copyWith(insuranceProviderId: () => null),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _clinicsView
                ? _ClinicResults(
                    doctors: list.value?.items ?? const [],
                    loading: list.isLoading,
                  )
                : PagedListView(
                    value: list,
                    onLoadMore: notifier.loadMore,
                    onRefresh: () =>
                        ref.refresh(doctorListProvider(_query).future),
                    empty: EmptyView(
                      message: _query.region != null
                          ? l10n.noDoctorsInRegion
                          : l10n.noDoctorsFound,
                      icon: _query.region != null
                          ? Icons.location_off
                          : Icons.search_off,
                      action: _query.region != null
                          // A region with no doctors is not a failed search: the way out is the
                          // whole country, not clearing everything the patient had set up.
                          ? OutlinedButton(
                              key: const Key('region-any-empty'),
                              onPressed: () => _applyQuery(
                                _query.copyWith(
                                  region: () => null,
                                  city: () => null,
                                ),
                              ),
                              child: Text(l10n.allRegions),
                            )
                          : hasFilters || (_query.text ?? '').isNotEmpty
                          ? OutlinedButton(
                              onPressed: () {
                                _search.clear();
                                _applyQuery(const DoctorQuery());
                              },
                              child: Text(l10n.clearFilters),
                            )
                          : null,
                    ),
                    itemBuilder: (context, doctor) => DoctorCard(
                      doctor: doctor,
                      onTap: () => context.push('/doctors/${doctor.slug}'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The clinics behind the doctors in the current results, one card each.
class _ClinicResults extends StatelessWidget {
  const _ClinicResults({required this.doctors, required this.loading});

  final List<Doctor> doctors;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final byClinic = <String, List<Doctor>>{};
    for (final d in doctors) {
      final c = d.clinic;
      if (c != null) byClinic.putIfAbsent(c.id, () => []).add(d);
    }
    if (byClinic.isEmpty) {
      return loading
          ? const LoadingView()
          : EmptyView(message: l10n.noResultsHint);
    }
    return ListView(
      key: const Key('clinicResults'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.lg,
      ),
      children: [
        for (final entry in byClinic.entries) ...[
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('clinicResult-${entry.key}'),
              onTap: () {
                final slug = entry.value.first.clinic?.slug;
                if (slug != null) context.push('/clinics/$slug');
              },
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                child: Row(
                  children: [
                    ClinicLogo(
                      name: entry.value.first.clinic!.name,
                      size: AppSizes.doctorAvatar,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value.first.clinic!.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (entry.value.first.clinic!.address != null)
                            Text(
                              entry.value.first.clinic!.address!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          Text(
                            l10n.clinicDoctorsCount(entry.value.length),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.muted,
                      textDirection: Directionality.of(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

/// A 44-high filter chip: white with a border, or teal-tinted once it is set.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: Material(
        color: selected ? AppColors.primaryContainer : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.chip,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.lg,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? AppColors.primaryPressed
                        : AppColors.inkSoft,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? AppColors.primaryPressed : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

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
import '../../clinic_signup/presentation/clinic_signup_banner.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../promotions/presentation/offers_strip.dart';
import '../../profile/presentation/language_switcher.dart';
import '../../search/domain/search_area.dart';
import '../../search/domain/search_suggestion.dart';
import '../../search/domain/specialty.dart';
import '../../search/presentation/specialty_icons.dart';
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

  /// The chosen governorate as the API named it, with its label in the reading language and the
  /// areas inside it. Kept from the picker so the home screen shows the name without asking the
  /// API again on every visit.
  String? _regionLabel;
  List<SearchAreaCity> _areas = const [];
  String? _city;
  String? _cityLabel;

  /// What the search box offers while the patient types. The text follows a short pause, so one
  /// answer covers a word instead of one request per letter.
  final _searchFocus = FocusNode();
  Timer? _suggestTimer;
  String _suggestText = '';
  bool _searchFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocus);
  }

  @override
  void dispose() {
    _suggestTimer?.cancel();
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearchFocus() {
    if (_searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  void _onSearchChanged(String value) {
    _suggestTimer?.cancel();
    final typed = value.trim();
    if (typed.length < 2) {
      if (_suggestText.isNotEmpty) setState(() => _suggestText = '');
      return;
    }
    _suggestTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _suggestText = typed);
    });
  }

  void _pickSuggestion(SearchSuggestion suggestion) {
    _suggestTimer?.cancel();
    setState(() => _suggestText = '');
    _searchFocus.unfocus();
    final doctor = suggestion.doctor;
    if (doctor != null) {
      context.push('/doctors/${doctor.slug}');
      return;
    }
    _openList(specialtyId: suggestion.specialty!.id);
  }

  void _openList({String? specialtyId}) {
    final text = _search.text.trim();
    context.push(
      Uri(
        path: '/doctors',
        queryParameters: {
          'specialtyId': ?(specialtyId ?? _specialtyId),
          'region': ?_region,
          'city': ?_city,
          if (text.isNotEmpty) 'q': text,
        },
      ).toString(),
    );
  }

  Future<void> _pickSpecialty(List<Specialty> items) async {
    final l10n = AppLocalizations.of(context);
    final picked = await _sheet<Specialty>(
      title: l10n.specialtiesTitle,
      anyLabel: l10n.allSpecialties,
      currentValue: _specialtyId,
      items: items,
      valueOf: (specialty) => specialty.id,
      labelOf: (specialty) => specialty.name,
    );
    if (picked == null || !mounted) return;
    setState(() => _specialtyId = picked.item?.id);
  }

  /// The governorates come from the API, so the sheet reads the provider itself: it fills in when
  /// the list arrives instead of opening empty, which is what the old one did.
  Future<void> _pickRegion() async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final picked = await _asyncSheet<SearchArea>(
      title: l10n.regionLabel,
      anyLabel: l10n.allRegions,
      currentValue: _region,
      items: (ref) => ref.watch(searchAreasProvider),
      valueOf: (area) => area.value,
      labelOf: (area) => area.label(english: english),
      onRetry: (ref) => ref.invalidate(searchAreasProvider),
    );
    if (picked == null || !mounted) return;
    final area = picked.item;
    setState(() {
      if (area?.value != _region) {
        _city = null;
        _cityLabel = null;
        _areas = const [];
      }
      _region = area?.value;
      _regionLabel = area?.label(english: english);
      _areas = area?.cities ?? const [];
    });
  }

  /// The areas inside the chosen governorate: the city or markaz the patient knows by name.
  Future<void> _pickCity() async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final picked = await _sheet<SearchAreaCity>(
      title: l10n.cityLabel,
      anyLabel: l10n.allCities,
      currentValue: _city,
      items: _areas,
      valueOf: (city) => city.value,
      labelOf: (city) => city.label(english: english),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _city = picked.item?.value;
      _cityLabel = picked.item?.label(english: english);
    });
  }

  /// A bottom sheet of choices. A null result means the patient closed it; [_Pick.item] is null
  /// when they chose the "any" row.
  Future<_Pick<T>?> _sheet<T>({
    required String title,
    required String anyLabel,
    required String? currentValue,
    required List<T> items,
    required String Function(T item) valueOf,
    required String Function(T item) labelOf,
  }) {
    return showModalBottomSheet<_Pick<T>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _SheetBody<T>(
        title: title,
        anyLabel: anyLabel,
        currentValue: currentValue,
        items: items,
        valueOf: valueOf,
        labelOf: labelOf,
      ),
    );
  }

  /// The same sheet, for a list the API is still answering: it shows the spinner and the retry
  /// inside itself and fills in the choices the moment they arrive.
  Future<_Pick<T>?> _asyncSheet<T>({
    required String title,
    required String anyLabel,
    required String? currentValue,
    required AsyncValue<List<T>> Function(WidgetRef ref) items,
    required String Function(T item) valueOf,
    required String Function(T item) labelOf,
    required void Function(WidgetRef ref) onRetry,
  }) {
    return showModalBottomSheet<_Pick<T>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final choices = items(ref);
          return _SheetBody<T>(
            title: title,
            anyLabel: anyLabel,
            currentValue: currentValue,
            items: choices.value,
            loading: choices.isLoading && !choices.hasValue,
            error: choices.hasError ? choices.error : null,
            onRetry: () => onRetry(ref),
            valueOf: valueOf,
            labelOf: labelOf,
          );
        },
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
    // The governorate and the areas inside it were named by the picker from the API's own list,
    // so nothing about them is written into the app and the home screen asks the API nothing
    // until a filter is opened.
    // What the two filters currently say, before the layout decides whether
    // they fit side by side.
    final specialtyLabel =
        specialties.value
            ?.where((x) => x.id == _specialtyId)
            .firstOrNull
            ?.name ??
        l10n.allSpecialties;
    final regionLabel = _regionLabel ?? l10n.allRegions;
    final cityLabelText = _cityLabel ?? l10n.allCities;
    ref.listen(
      localeProvider,
      (_, _) => setState(() {
        _specialtyId = null;
        _region = null;
        _regionLabel = null;
        _areas = const [];
        _city = null;
        _cityLabel = null;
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
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              // The app's own mark, the same artwork as the installed launcher icon.
              child: Image.asset(
                'assets/brand/app_icon.png',
                key: const Key('brandMark'),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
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
              const ClinicSignupBanner(),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const Key('searchField'),
                controller: _search,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                onChanged: _onSearchChanged,
                // A tap anywhere off the field puts the keyboard away.
                onTapOutside: (_) => _searchFocus.unfocus(),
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
              if (_searchFocused && _suggestText.isNotEmpty)
                _Suggestions(text: _suggestText, onPick: _pickSuggestion),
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
                    onTap: _pickRegion,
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
              // The areas inside the chosen governorate: the town or markaz a patient
              // knows their way around, so the search can be narrowed past the province.
              if (multiBranch && _areas.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: AppSpacing.md),
                  child: _Selector(
                    key: const Key('citySelector'),
                    icon: Icons.location_city_outlined,
                    label: cityLabelText,
                    onTap: _pickCity,
                  ),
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
                                specialtyIcon(items[i].id),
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

/// The rows under the search box: the doctors the server matched on what was typed and the
/// platform's specialties whose name contains it. A tap opens the doctor's page or filters the
/// results by that specialty; the keyboard goes away with the choice.
class _Suggestions extends ConsumerWidget {
  const _Suggestions({required this.text, required this.onPick});

  final String text;
  final void Function(SearchSuggestion suggestion) onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(searchSuggestionsProvider(text));
    final items = answer.value ?? const <SearchSuggestion>[];
    if (items.isEmpty) return const SizedBox.shrink();
    // The rows count as part of the field, so tapping one does not count as a tap outside it.
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.sm),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [for (final suggestion in items) _row(suggestion)],
          ),
        ),
      ),
    );
  }

  Widget _row(SearchSuggestion suggestion) {
    final doctor = suggestion.doctor;
    if (doctor != null) {
      final specialty = doctor.specialty;
      final clinic = doctor.clinic;
      final where = <String>[];
      if (specialty != null) where.add(specialty.name);
      if (clinic != null) where.add(clinic.name);
      return ListTile(
        key: Key('suggestion-${doctor.id}'),
        leading: const Icon(Icons.person_outline),
        title: Text(doctor.name),
        subtitle: where.isEmpty ? null : Text(where.join(' · ')),
        onTap: () => onPick(suggestion),
      );
    }
    final specialty = suggestion.specialty!;
    return ListTile(
      key: Key('suggestion-${specialty.id}'),
      leading: const Icon(Icons.health_and_safety_outlined),
      title: Text(specialty.name),
      onTap: () => onPick(suggestion),
    );
  }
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

/// The inside of a picker sheet: the title, the "any" row and one row per choice, scrolling
/// inside a capped height so a list of governorates never runs off the screen.
class _SheetBody<T> extends StatelessWidget {
  const _SheetBody({
    required this.title,
    required this.anyLabel,
    required this.currentValue,
    required this.items,
    required this.valueOf,
    required this.labelOf,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  final String title;
  final String anyLabel;
  final String? currentValue;
  final List<T>? items;
  final String Function(T item) valueOf;
  final String Function(T item) labelOf;
  final bool loading;
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final choices = items;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (error != null)
              ErrorView(error: error!, onRetry: onRetry)
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      key: const Key('pick-any'),
                      title: Text(anyLabel),
                      selected: currentValue == null,
                      onTap: () => Navigator.of(context).pop(_Pick<T>(null)),
                    ),
                    for (final item in choices ?? const [])
                      ListTile(
                        key: Key('pick-${valueOf(item)}'),
                        title: Text(labelOf(item)),
                        selected: currentValue == valueOf(item),
                        onTap: () => Navigator.of(context).pop(_Pick<T>(item)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a picker sheet returns: [item] is the chosen entry, or null for the "any" row.
class _Pick<T> {
  const _Pick(this.item);

  final T? item;
}

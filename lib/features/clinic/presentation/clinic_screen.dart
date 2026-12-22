import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/env_provider.dart';
import '../../../core/links/clinic_links.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/clinic_chip.dart';
import '../../profile/presentation/place_labels.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/doctor_card.dart';
import '../../booking/presentation/booking_limits.dart';
import '../../promotions/domain/promotion.dart';
import '../../promotions/presentation/offers_strip.dart';
import '../../promotions/presentation/promotions_providers.dart';
import '../../search/domain/doctor_query.dart';
import '../../search/presentation/search_providers.dart';
import '../data/clinic_repository.dart';
import '../domain/clinic_page.dart';
import 'clinic_report_sheet.dart';

// The clinic's page is server-localized, so it reloads on language change.
final clinicPageProvider = FutureProvider.autoDispose
    .family<ClinicPage, String>((ref, slug) {
      ref.watch(localeProvider);
      return ref.watch(clinicRepositoryProvider).clinic(slug).unwrap();
    });

/// One clinic as a place: its cover and logo, address, region and the doctors
/// who work there. Patients can book at any of them with the same account.
class ClinicScreen extends ConsumerWidget {
  const ClinicScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final page = ref.watch(clinicPageProvider(slug));
    final origin = ref.watch(envProvider).apiBaseUrl;

    return Scaffold(
      body: page.when(
        loading: () => Scaffold(
          appBar: AppBar(title: Text(l10n.clinicLabel)),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          appBar: AppBar(title: Text(l10n.clinicLabel)),
          body: ErrorView(
            error: error,
            onRetry: () => ref.invalidate(clinicPageProvider(slug)),
          ),
        ),
        data: (clinic) {
          final cover = resolveImageUrl(origin, clinic.coverImageUrl);
          final phone = (clinic.phone ?? '').trim();
          final whatsapp = whatsappNumber(phone);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: cover == null
                        ? Container(color: AppColors.primaryContainer)
                        : Image.network(
                            cover,
                            key: const Key('clinicCover'),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: AppColors.primaryContainer),
                          ),
                  ),
                  PositionedDirectional(
                    top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
                    start: AppSpacing.screen,
                    child: _RoundBack(
                      onTap: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: -AppSizes.clinicLogoLarge / 2,
                    start: AppSpacing.screen,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg + 3),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: ClinicLogo(
                          name: clinic.name,
                          logoUrl: clinic.logoUrl,
                          size: AppSizes.clinicLogoLarge,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSizes.clinicLogoLarge / 2 + AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clinic.name,
                      key: const Key('clinicName'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_where(context, ref, clinic).isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: AppSpacing.xs + 2),
                          Expanded(
                            child: Text(
                              _where(context, ref, clinic),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ClinicBookingCounter(clinicId: clinic.id),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        if (phone.isNotEmpty) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('callClinic'),
                              onPressed: () =>
                                  launchUrl(Uri(scheme: 'tel', path: phone)),
                              icon: const Icon(Icons.call_outlined),
                              label: Text(l10n.callClinic),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        if (whatsapp.isNotEmpty) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('whatsappClinic'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.successSoft,
                                foregroundColor: AppColors.success,
                                side: const BorderSide(
                                  color: AppColors.successSoft,
                                ),
                              ),
                              onPressed: () => launchUrl(
                                Uri.https('wa.me', '/$whatsapp'),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(Icons.chat_outlined),
                              label: Text(l10n.whatsappClinic),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('getDirections'),
                        onPressed: () => launchUrl(
                          clinicDirectionsUri(
                            name: clinic.name,
                            address: clinic.address,
                          ),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.directions_outlined),
                        label: Text(l10n.getDirections),
                      ),
                    ),
                    // «بلّغ عن العيادة»: one small link under the clinic's own details and away from the booking
                    // button. It is there only while the clinic takes reports.
                    if (clinic.reportsEnabled)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const Key('reportClinic'),
                          onPressed: () =>
                              showClinicReportSheet(context, ref, slug: slug),
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          label: Text(l10n.reportClinicLink),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    // The offers that belong to this clinic, in its own page: a
                    // code shown here is valid here.
                    if (_offersFor(ref, clinic.id).isNotEmpty) ...[
                      Text(
                        l10n.clinicOffersTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        height: offersStripHeight(
                          context,
                          withBanner: _offersFor(
                            ref,
                            clinic.id,
                          ).any((offer) => offer.hasBanner),
                        ),
                        child: ListView.separated(
                          key: const Key('clinicOffers'),
                          scrollDirection: Axis.horizontal,
                          itemCount: _offersFor(ref, clinic.id).length,
                          separatorBuilder: (context, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) => OfferCard(
                            offer: _offersFor(ref, clinic.id)[index],
                            insideClinic: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    Text(
                      l10n.clinicDoctorsTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ClinicDoctors(slug: clinic.slug),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The public offers that belong to this clinic. A code works only at the
  /// clinic it was made for, so nothing from another clinic is listed here.
  List<Promotion> _offersFor(WidgetRef ref, String clinicId) => [
    for (final offer
        in ref.watch(promotionsProvider).value ?? const <Promotion>[])
      if (offer.clinicId == clinicId) offer,
  ];

  /// Address, city and region, without repeating the ones that are empty.
  String _where(BuildContext context, WidgetRef ref, ClinicPage clinic) {
    final city = clinic.city == null
        ? null
        : placeLabel(context, ref, clinic.city!);
    final region = clinic.region == null
        ? null
        : placeLabel(context, ref, clinic.region!);
    return clinicWhere(clinic.address, city, region);
  }
}

/// Address, city and region as one line, skipping the empty ones and any part
/// the line already says: a clinic whose city and region are both Cairo reads
/// "Cairo", not "Cairo · Cairo", and an address that already ends with the
/// city ("12 Tahrir Square, Downtown, Cairo") does not get it appended again.
String clinicWhere(String? address, String? city, String? region) {
  final parts = <String>[];
  for (final part in [address, city, region]) {
    final text = (part ?? '').trim();
    if (text.isEmpty) continue;
    if (parts.any((kept) => _alreadySays(kept, text))) continue;
    parts.add(text);
  }
  return parts.join(' · ');
}

/// Whether [kept] already says [text]: the same words, or one of its pieces.
/// An address is written as comma-separated pieces, so the city usually sits
/// in the last one.
bool _alreadySays(String kept, String text) {
  final wanted = _plain(text);
  if (wanted.isEmpty) return true;
  return _plain(kept)
      .split(RegExp(r'[,،;·/\-–—]'))
      .any((piece) => piece.trim() == wanted);
}

/// Lowercased with single spaces, so casing and spacing never make two copies
/// of the same name look different.
String _plain(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// A 44x44 back button on the cover: white, bordered, mirrors with direction.
class _RoundBack extends StatelessWidget {
  const _RoundBack({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        key: const Key('clinicBack'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSizes.minTouch,
          child: Icon(
            Icons.arrow_back,
            size: 20,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

/// The clinic's doctors, listed on the clinic page itself (first page).
class _ClinicDoctors extends ConsumerWidget {
  const _ClinicDoctors({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(doctorListProvider(DoctorQuery(clinic: slug)));
    return list.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => ErrorView(
        error: error,
        onRetry: () =>
            ref.invalidate(doctorListProvider(DoctorQuery(clinic: slug))),
      ),
      data: (page) => Column(
        key: const Key('clinicDoctors'),
        children: [
          for (final doctor in page.items) ...[
            DoctorCard(
              showClinic: false,
              doctor: doctor,
              onTap: () => context.push('/doctors/${doctor.slug}'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

/// The clinic phone as a wa.me number, or '' unless it is an Egyptian mobile
/// (+20 1x xxxx xxxx, also written 0020... or 01...).
String whatsappNumber(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  final match = RegExp(r'^(?:0020|20|0)?(1[0125]\d{8})$').firstMatch(digits);
  return match == null ? '' : '20${match.group(1)}';
}

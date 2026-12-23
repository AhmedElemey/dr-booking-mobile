import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/links/clinic_links.dart';
import '../../../shared/widgets/doctor_avatar.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/rating_stars.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../../favorites/presentation/favorite_heart.dart';
import '../../reviews/presentation/review_tile.dart';
import '../../reviews/presentation/reviews_providers.dart';
import '../domain/doctor.dart';
import 'doctor_providers.dart';

class DoctorProfileScreen extends ConsumerWidget {
  const DoctorProfileScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final doctor = ref.watch(doctorProvider(slug));
    return Scaffold(
      appBar: AppBar(
        actions: [
          // The patient's heart, once the doctor is loaded: it needs his id, and the switch decides whether it exists.
          if (doctor.hasValue)
            FavoriteHeart(
              doctorId: doctor.requireValue.id,
              enabled: doctor.requireValue.favoritesEnabled,
            ),
        ],
      ),
      body: doctor.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(doctorProvider(slug)),
        ),
        data: (doctor) => _ProfileBody(doctor: doctor, slug: slug),
      ),
      bottomNavigationBar: doctor.hasValue
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: FilledButton(
                  key: const Key('bookAppointment'),
                  onPressed: () => context.push('/doctors/$slug/slots'),
                  child: Text(l10n.bookAppointment),
                ),
              ),
            )
          : null,
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.doctor, required this.slug});

  final Doctor doctor;
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(featuresProvider);
    // The doctor's own answer decides the rating, the video badge and the insurers (the API leaves
    // them out when his clinic has the switch off); the reviews section asks his clinic directly,
    // because a clinic override never shows in the deployment-wide answer.
    final clinicId = doctor.clinic?.id;
    final clinicFeatures = clinicId == null
        ? null
        : ref.watch(clinicFeaturesProvider(clinicId)).value;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final clinic = doctor.clinic;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
      children: [
        Row(
          children: [
            DoctorAvatar(
              name: doctor.name,
              photoUrl: doctor.photoUrl,
              radius: 40,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doctor.name, style: theme.textTheme.headlineSmall),
                  if (doctor.specialty != null)
                    Text(
                      doctor.specialty!.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  if (doctor.yearsExperience != null)
                    Text(
                      l10n.yearsExperience(doctor.yearsExperience!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (doctor.rating != null) ...[
                    const SizedBox(height: 4),
                    RatingBadge(rating: doctor.rating!, large: true),
                  ],
                  if (doctor.offersVideo) ...[
                    const SizedBox(height: 6),
                    Pill(
                      key: const Key('videoBadge'),
                      label: l10n.videoVisit,
                      icon: Icons.videocam_outlined,
                    ),
                  ],
                  if (doctor.verified) ...[
                    const SizedBox(height: 6),
                    Pill(
                      key: const Key('verifiedBadge'),
                      label: l10n.doctorVerified,
                      icon: Icons.verified_outlined,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.payments_outlined),
            // A doctor who hides his own prices leaves the fee out; the price
            // line still shows and says where the price is instead.
            title: Text(
              doctor.consultationFeeEgp == null
                  ? l10n.priceAtClinic
                  : l10n.consultationFee(
                      l10n.priceEgp(doctor.consultationFeeEgp!),
                    ),
            ),
            subtitle: Text(
              features.onlinePayments
                  ? l10n.payOnlineOrClinic
                  : l10n.payAtClinic,
            ),
          ),
        ),
        if ((doctor.bio ?? '').isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(l10n.aboutSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(doctor.bio!, style: theme.textTheme.bodyLarge),
        ],
        if (clinic != null) ...[
          const SizedBox(height: 20),
          Text(l10n.clinicSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          // One shape for both rows: an 18px icon, the text, then an 18px icon
          // on the far edge. The same icon size and the same padding on each row
          // put the clinic name and the address on one line and the chevron and
          // the directions icon in one column. Each row is at least 48 high, so
          // the whole row is its tap target, and the card keeps the same 6 above
          // the first row and below the last one.
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
              child: Column(
                children: [
                  _ClinicRow(
                    key: const Key('openClinicPage'),
                    icon: Icons.business_outlined,
                    label: clinic.name,
                    style: theme.textTheme.titleSmall,
                    tooltip: l10n.clinicLabel,
                    trailing: clinic.slug == null ? null : Icons.chevron_right,
                    onTap: clinic.slug == null
                        ? null
                        : () => context.push('/clinics/${clinic.slug}'),
                  ),
                  if ((clinic.address ?? '').isNotEmpty)
                    // The address is a way to the place, not a dead line: a tap opens the same Google
                    // Maps search the clinic page's Directions button opens.
                    _ClinicRow(
                      key: const Key('openClinicMap'),
                      icon: Icons.place_outlined,
                      label: clinic.address!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      trailing: Icons.directions_outlined,
                      trailingColor: theme.colorScheme.primary,
                      onTap: () => launchUrl(
                        clinicDirectionsUri(
                          name: clinic.name,
                          address: clinic.address,
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (doctor.insuranceProviders.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(l10n.insuranceLabel, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            key: const Key('acceptedInsurers'),
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final insurer in doctor.insuranceProviders)
                Chip(
                  avatar: const Icon(
                    Icons.health_and_safety_outlined,
                    size: 18,
                  ),
                  label: Text(insurer.name),
                ),
            ],
          ),
        ],
        if (doctor.services.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(l10n.servicesSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                for (final service in doctor.services)
                  ListTile(
                    title: Text(service.name),
                    subtitle: service.durationMinutes == null
                        ? null
                        : Text(l10n.minutesShort(service.durationMinutes!)),
                    trailing: service.priceEgp == null
                        ? Text(l10n.priceAtClinic)
                        : Text(l10n.priceEgp(service.priceEgp!)),
                  ),
              ],
            ),
          ),
        ],
        if (clinicFeatures?.reviews ?? false)
          _ReviewsSection(doctor: doctor, slug: slug),
      ],
    );
  }
}

/// Rating summary, the latest reviews and a link to all of them.
class _ReviewsSection extends ConsumerWidget {
  const _ReviewsSection({required this.doctor, required this.slug});

  final Doctor doctor;
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reviews = ref.watch(doctorReviewsProvider(slug)).value?.items;
    return Column(
      key: const Key('reviewsSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Text(l10n.reviewsTitle, style: theme.textTheme.titleMedium),
            const Spacer(),
            if (doctor.rating != null)
              RatingBadge(rating: doctor.rating!, large: true),
          ],
        ),
        const SizedBox(height: 8),
        if (reviews == null)
          const SizedBox(height: 60, child: LoadingView())
        else if (reviews.isEmpty)
          Text(l10n.noReviews)
        else ...[
          for (final review in reviews.take(3)) ...[
            ReviewTile(review: review),
            const SizedBox(height: 8),
          ],
          TextButton(
            key: const Key('seeAllReviews'),
            onPressed: () => context.push('/doctors/$slug/reviews'),
            child: Text(l10n.seeAllReviews),
          ),
        ],
      ],
    );
  }
}

/// One row of the clinic card on the doctor page: an 18px icon, the text, and
/// an optional 18px icon on the far edge.
///
/// Both rows of the card use this shape, so the clinic name and the address
/// start at the same edge and the chevron and the directions icon share one
/// column. A row is at least 48 high, which is the row's tap target, and a long
/// address wraps inside its own space without moving either icon.
class _ClinicRow extends StatelessWidget {
  const _ClinicRow({
    super.key,
    required this.icon,
    required this.label,
    required this.style,
    this.trailing,
    this.trailingColor,
    this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final TextStyle? style;
  final IconData? trailing;
  final Color? trailingColor;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final trailingIcon = trailing;
    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
                  child: Text(label, style: style),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                Icon(trailingIcon, size: 18, color: trailingColor),
              ],
            ],
          ),
        ),
      ),
    );
    final message = tooltip;
    if (message != null) row = Tooltip(message: message, child: row);
    return row;
  }
}

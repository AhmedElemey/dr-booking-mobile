import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import '../../../core/format/clinic_time.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../domain/promotion.dart';
import 'promotions_providers.dart';

/// The height of a horizontal offers strip: one card plus room for a larger
/// system text size. The home screen and a clinic's page both use it, so the
/// two never drift apart.
double offersStripHeight(BuildContext context) =>
    196 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

/// The "Offers" section of the home screen: a horizontal strip of public
/// promotions. Hidden when the feature is off, while loading, when there are
/// none, and when they cannot be loaded.
class OffersStrip extends ConsumerWidget {
  const OffersStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(featuresProvider.select((f) => f.promotions));
    if (!enabled) return const SizedBox.shrink();
    final offers = ref.watch(homePromotionsProvider).value;
    if (offers == null || offers.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const Key('offersStrip'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(l10n.offersTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          // The card is a fixed 196 tall stack of discount, title, clinic,
          // description and the code row. A larger system text size needs
          // more room, so the strip grows with the text instead of clipping
          // the card's contents.
          height: offersStripHeight(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: offers.length,
            separatorBuilder: (context, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) => OfferCard(offer: offers[index]),
          ),
        ),
      ],
    );
  }
}

class OfferCard extends ConsumerWidget {
  const OfferCard({super.key, required this.offer, this.insideClinic = false});

  final Promotion offer;

  /// True on the clinic's own page: the clinic is obvious there, and tapping
  /// only picks the code up rather than opening the clinic again.
  final bool insideClinic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final number = NumberFormat.decimalPattern(locale);
    final value = offer.discountType == DiscountType.percent
        ? l10n.offerPercent(number.format(offer.value))
        : l10n.offerFixed(number.format(offer.value));
    // A platform coupon belongs to no clinic, so the card says so beside the
    // discount instead of naming one clinic.
    final platformChip = !offer.platformOffer
        ? null
        : DecoratedBox(
            key: const Key('offer-platform-chip'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: theme.colorScheme.primary),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 8,
                vertical: 2,
              ),
              child: Text(
                l10n.offerPlatform,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
    final codeChip = DecoratedBox(
      key: const Key('offer-code-chip'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 3,
        ),
        child: Text(
          offer.code,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSecondaryContainer,
            letterSpacing: 1,
          ),
        ),
      ),
    );
    final validUntil = offer.validTo == null
        ? null
        : Text(
            key: const Key('offer-valid-until'),
            l10n.offerValidUntil(
              DateFormat.MMMd(locale)
                  .format(ClinicTime.parseDate(offer.validTo!)),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
            ),
          );
    // A large system text size makes the code chip alone as wide as the card,
    // so the date goes under it instead of both overflowing the row.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return SizedBox(
      width: 264,
      child: Material(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('offer-${offer.code}'),
          onTap: () {
            ref
                .read(selectedCouponProvider.notifier)
                .select(offer.code, clinicId: offer.clinicId);
            // The platform's campaign is not any one clinic's, so the card
            // opens the doctors search and the code is applied wherever the
            // patient books.
            if (offer.platformOffer) {
              context.push('/doctors');
              return;
            }
            // A code belongs to one clinic: the card takes the patient there so
            // the code is waiting in its place at checkout instead of being
            // refused at another clinic.
            final slug = offer.clinicSlug;
            if (!insideClinic && slug != null && slug.isNotEmpty) {
              context.push('/clinics/$slug');
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.offerSaved(offer.code))),
            );
          },
          child: Padding(
            padding: const EdgeInsetsDirectional.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  key: const Key('offer-top-row'),
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (platformChip != null) ...[
                      const SizedBox(width: 8),
                      platformChip,
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                if (offer.platformOffer)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text(
                      offer.appliesToAllClinics
                          ? l10n.offerAllClinics
                          : l10n.offerSelectedClinics(
                              number.format(offer.clinicCount),
                            ),
                      key: const Key('offerReach'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (!insideClinic && (offer.clinicName ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text(
                      l10n.offerAtClinic(offer.clinicName!),
                      key: const Key('offerClinic'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if ((offer.description ?? '').isNotEmpty)
                  Text(
                    offer.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                const Spacer(),
                if (largeText)
                  Column(
                    key: const Key('offer-bottom-row'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      codeChip,
                      if (validUntil != null) ...[
                        const SizedBox(height: 4),
                        validUntil,
                      ],
                    ],
                  )
                else
                  Row(
                    key: const Key('offer-bottom-row'),
                    children: [
                      codeChip,
                      const SizedBox(width: 8),
                      if (validUntil != null) Flexible(child: validUntil),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

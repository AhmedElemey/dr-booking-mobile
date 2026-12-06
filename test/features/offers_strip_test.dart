import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/offers_strip.dart';

/// The card is 264 wide inside a 176-high strip on the home screen; a long code
/// next to the validity date used to squeeze the date into "Valid until ...".
const offer = Promotion(
  code: 'WELCOME10',
  title: '10% off for new patients',
  description: '10% off your first booking (up to EGP 100).',
  discountType: DiscountType.percent,
  value: 10,
  validTo: '2027-02-21',
);

void main() {
  Future<void> pump(WidgetTester tester, String lang) => tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 264,
              height: 176,
              child: OfferCard(offer: offer),
            ),
          ),
        ),
      ),
    ),
  );

  for (final lang in ['en', 'ar']) {
    testWidgets('the validity date fits beside the code ($lang)', (
      tester,
    ) async {
      await pump(tester, lang);
      await tester.pumpAndSettle();

      // The bottom row used to hold a Spacer beside the date's Flexible, so the
      // two split the leftover width and the date always truncated. The date
      // must be allowed every pixel the code chip leaves, minus the 8px gap.
      final row = tester.renderObject<RenderBox>(
        find.byKey(const Key('offer-bottom-row')),
      );
      final chip = tester.renderObject<RenderBox>(
        find.byKey(const Key('offer-code-chip')),
      );
      final date = tester.renderObject<RenderBox>(
        find.byKey(const Key('offer-valid-until')),
      );
      expect(
        date.constraints.maxWidth,
        moreOrLessEquals(row.size.width - chip.size.width - 8),
      );
    });
  }
}

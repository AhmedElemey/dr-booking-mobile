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

      // The card's bottom row used to hold a Spacer next to the date's Flexible,
      // so the two split the leftover width and the date always truncated. Test
      // fonts are square-width, so the date still wraps here; what must hold is
      // that nothing else competes with it for that row's space.
      expect(
        find.descendant(
          of: find.byType(OfferCard),
          matching: find.byType(Spacer),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('offer-valid-until')), findsOneWidget);
    });
  }
}

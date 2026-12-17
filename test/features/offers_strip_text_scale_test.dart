import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/offers_strip.dart';
import 'package:moonlight/features/promotions/presentation/promotions_providers.dart';

import '../support/fixed_features.dart';

const _offer = Promotion(
  code: 'WELCOME10',
  title: '10% off for new patients',
  description: '10% off your first booking (up to EGP 100).',
  discountType: DiscountType.percent,
  value: 10,
  validTo: '2027-02-21',
);

/// The offers strip was pinned to 196dp. With a 1.6x system text size the card's
/// Column (discount, title, clinic, description, code row) needs more than
/// that and overflowed, clipping the card.
void main() {
  testWidgets('the offers strip grows with a 1.6x system text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136); // 320x568
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuresOverride((f) => f.copyWith(promotions: true)),
          // The home strip reads the console-approved list; the clinic card
          // below still reads the clinic's own list.
          homePromotionsProvider.overrideWith((ref) async => const [_offer]),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: OffersStrip()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'the offer card must not overflow at 1.6x text',
    );
    expect(find.byKey(const Key('offersStrip')), findsOneWidget);
  });

  testWidgets('a clinic page strip grows the same way at 1.6x', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuresOverride((f) => f.copyWith(promotions: true)),
          promotionsProvider.overrideWith((ref) async => const [_offer]),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => SizedBox(
                width: 320,
                height: offersStripHeight(context),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    OfferCard(offer: _offer, insideClinic: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'the clinic card must not overflow at 1.6x text',
    );
  });
}

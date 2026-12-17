import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/offers_strip.dart';
import 'package:moonlight/features/promotions/presentation/promotions_providers.dart';

import '../support/fixed_features.dart';

const _plain = Promotion(
  code: 'WELCOME10',
  title: '10% off for new patients',
  description: '10% off your first booking (up to EGP 100).',
  discountType: DiscountType.percent,
  value: 10,
  validTo: '2027-02-21',
);

const _bannered = Promotion(
  code: 'WELCOME10',
  title: '10% off for new patients',
  description: '10% off your first booking (up to EGP 100).',
  discountType: DiscountType.percent,
  value: 10,
  validTo: '2027-02-21',
  imageUrl: 'https://storage.example/offers/welcome10.png',
);

void main() {
  Future<void> pumpStrip(WidgetTester tester, List<Promotion> offers) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuresOverride((f) => f.copyWith(promotions: true)),
          homePromotionsProvider.overrideWith((ref) async => offers),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: OffersStrip()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('an offer with a banner gets the 16:9 band above its text', (
    tester,
  ) async {
    await pumpStrip(tester, const [_bannered]);

    final banner = find.byKey(const Key('offer-banner'));
    expect(banner, findsOneWidget);
    final size = tester.getSize(banner);
    expect(size.width, moreOrLessEquals(offerCardWidth));
    // 16:9 of the card's width, the shape the console asks clinics for.
    expect(size.height, moreOrLessEquals(offerCardWidth * 9 / 16));
    expect(tester.takeException(), isNull);
    // The card's own contents are still there, under the banner.
    expect(find.text('10% off for new patients'), findsOneWidget);
    expect(find.byKey(const Key('offer-code-chip')), findsOneWidget);
  });

  testWidgets('an offer without a banner keeps the plain card', (tester) async {
    await pumpStrip(tester, const [_plain]);

    expect(find.byKey(const Key('offer-banner')), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.text('10% off for new patients'), findsOneWidget);
    expect(find.byKey(const Key('offer-code-chip')), findsOneWidget);
    // Today's card, exactly: the 196 the strip gives a card with no banner.
    expect(
      tester.getSize(find.byKey(const Key('offer-WELCOME10'))).height,
      moreOrLessEquals(196),
    );
  });

  testWidgets('the strip makes room for the banner instead of clipping', (
    tester,
  ) async {
    await pumpStrip(tester, const [_bannered]);

    // The band is added to the card rather than taken out of the text under
    // it, so the strip gives the card today's 196 plus the banner's height.
    expect(
      tester.getSize(find.byKey(const Key('offer-WELCOME10'))).height,
      moreOrLessEquals(196 + offerBannerHeight),
    );
  });

  testWidgets('a larger text size does not stretch the banner band', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpStrip(tester, const [_bannered]);

    // The band is a picture at the card's 16:9 shape: only the text grows with
    // the system setting, so the card is 196 scaled plus the band's own height,
    // and nothing is clipped or left empty.
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('offer-WELCOME10'))).height,
      moreOrLessEquals(196 * 1.6 + offerBannerHeight),
    );
    expect(
      tester.getSize(find.byKey(const Key('offer-banner'))).height,
      moreOrLessEquals(offerBannerHeight),
    );
    expect(find.byKey(const Key('offer-bottom-row')), findsOneWidget);
  });

  test('the banner travels in the API payload', () {
    final parsed = Promotion.fromJson(const {
      'code': 'WELCOME10',
      'title': '10% off',
      'discountType': 'Percent',
      'value': 10,
      'validTo': '2027-02-21',
      'imageUrl': 'https://storage.example/offers/welcome10.png',
    });
    expect(parsed.imageUrl, 'https://storage.example/offers/welcome10.png');
    expect(parsed.hasBanner, isTrue);
    // An offer the console never gave a banner to stays plain.
    final plain = Promotion.fromJson(const {
      'code': 'WELCOME10',
      'title': '10% off',
      'discountType': 'Percent',
      'value': 10,
      'validTo': '2027-02-21',
    });
    expect(plain.imageUrl, isNull);
    expect(plain.hasBanner, isFalse);
  });
}

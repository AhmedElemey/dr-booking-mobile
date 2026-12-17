import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/offers_strip.dart';

/// A platform coupon reaches several clinics rather than one.
const _platform = Promotion(
  code: 'PLATFORM20',
  title: '20% off your first visit',
  discountType: DiscountType.percent,
  value: 20,
  platformOffer: true,
  appliesToAllClinics: false,
  clinicCount: 3,
);

const _everywhere = Promotion(
  code: 'PLATFORM15',
  title: '15% off child check-ups',
  discountType: DiscountType.percent,
  value: 15,
  platformOffer: true,
  appliesToAllClinics: true,
  clinicCount: 4,
);

const _clinicOffer = Promotion(
  code: 'SMILE20',
  title: '20% off your first visit',
  discountType: DiscountType.percent,
  value: 20,
  clinicId: 'clinic-1',
  clinicName: 'Nile Smile Dental Clinic',
  clinicSlug: 'nile-smile',
);

Future<ProviderContainer> _pump(WidgetTester tester, Promotion offer) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(body: OfferCard(offer: offer)),
      ),
      GoRoute(
        path: '/doctors',
        builder: (context, state) =>
            const Scaffold(body: Text('doctor search')),
      ),
      GoRoute(
        path: '/clinics/:slug',
        builder: (context, state) =>
            Scaffold(body: Text('opened ${state.pathParameters['slug']}')),
      ),
    ],
  );
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
      ),
    ),
  );
  return container;
}

void main() {
  testWidgets('a platform offer says so and how many clinics it reaches', (
    tester,
  ) async {
    await _pump(tester, _platform);

    expect(find.byKey(const Key('offer-platform-chip')), findsOneWidget);
    expect(find.text('Platform offer'), findsOneWidget);
    expect(find.text('Selected clinics: 3'), findsOneWidget);
    // Not a clinic's offer, so the card names no clinic.
    expect(find.byKey(const Key('offerClinic')), findsNothing);
  });

  testWidgets('a platform offer opens the doctors search, not a clinic', (
    tester,
  ) async {
    await _pump(tester, _platform);

    await tester.tap(find.byKey(const Key('offer-PLATFORM20')));
    await tester.pumpAndSettle();

    expect(find.text('doctor search'), findsOneWidget);
  });

  testWidgets('a platform offer valid everywhere says exactly that', (
    tester,
  ) async {
    await _pump(tester, _everywhere);

    expect(find.text('Valid at every clinic'), findsOneWidget);
    expect(find.textContaining('Selected clinics'), findsNothing);
  });

  testWidgets("a clinic's own offer carries no platform badge", (tester) async {
    await _pump(tester, _clinicOffer);

    expect(find.byKey(const Key('offer-platform-chip')), findsNothing);
    expect(find.byKey(const Key('offerReach')), findsNothing);
    expect(find.text('Only at Nile Smile Dental Clinic'), findsOneWidget);
  });

  test('the platform fields travel in the API payload', () {
    final parsed = Promotion.fromJson(const {
      'code': 'PLATFORM20',
      'title': '20% off',
      'discountType': 'Percent',
      'value': 20,
      'validTo': '2027-02-21',
      'clinicId': null,
      'clinicName': null,
      'clinicSlug': null,
      'platformOffer': true,
      'appliesToAllClinics': false,
      'clinicCount': 3,
    });
    expect(parsed.platformOffer, isTrue);
    expect(parsed.appliesToAllClinics, isFalse);
    expect(parsed.clinicCount, 3);

    // A clinic's offer, and an older payload without the fields.
    final clinic = Promotion.fromJson(const {
      'code': 'SMILE20',
      'title': '20% off',
      'discountType': 'Percent',
      'value': 20,
      'validTo': '2027-02-21',
    });
    expect(clinic.platformOffer, isFalse);
    expect(clinic.appliesToAllClinics, isFalse);
    expect(clinic.clinicCount, 0);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/offers_strip.dart';
import 'package:moonlight/features/promotions/presentation/promotions_providers.dart';

const _offer = Promotion(
  code: 'SMILE20',
  title: '20% off your first visit',
  discountType: DiscountType.percent,
  value: 20,
  clinicId: 'clinic-1',
  clinicName: 'Nile Smile Dental Clinic',
  clinicSlug: 'nile-smile',
);

void main() {
  test('a code is only pre-filled at the clinic it belongs to', () {
    const saved = SelectedCoupon(code: 'SMILE20', clinicId: 'clinic-1');
    expect(couponAppliesToClinic(saved, 'clinic-1'), isTrue);
    expect(couponAppliesToClinic(saved, 'clinic-2'), isFalse);
    // Older payloads carry no clinic, and keep the old behaviour.
    expect(
      couponAppliesToClinic(const SelectedCoupon(code: 'OLD'), 'clinic-2'),
      isTrue,
    );
    expect(couponAppliesToClinic(null, 'clinic-1'), isFalse);
  });

  testWidgets('the offer card names its clinic and opens that clinic', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(body: OfferCard(offer: _offer)),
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

    expect(find.text('Only at Nile Smile Dental Clinic'), findsOneWidget);

    await tester.tap(find.byKey(const Key('offer-SMILE20')));
    await tester.pumpAndSettle();

    expect(find.text('opened nile-smile'), findsOneWidget);
    final picked = container.read(selectedCouponProvider);
    expect(picked?.code, 'SMILE20');
    expect(picked?.clinicId, 'clinic-1');
  });
}

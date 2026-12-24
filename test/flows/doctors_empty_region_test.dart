import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

/// The mock clinic sits in Cairo, so Dakahlia is a governorate the patient can pick that has no
/// doctors in it at all - the case he reported.
const _emptyRegion = 'Dakahlia';

void main() {
  testWidgets('a region with no doctors says so and offers all regions back', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar');
    containerOf(tester)
        .read(routerProvider)
        .go('/doctors?region=$_emptyRegion');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'لا يوجد أطباء في هذه المنطقة. جرّب منطقة أخرى أو اعرض كل المناطق.',
      ),
      findsOneWidget,
    );
    final back = find.byKey(const Key('region-any-empty'));
    expect(back, findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();

    // Back to every region: the region filter is gone from the address, and the empty
    // region view with it.
    expect(find.byKey(const Key('region-any-empty')), findsNothing);
    expect(
      containerOf(tester)
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .toString(),
      isNot(contains('region=')),
    );
  });

  testWidgets('the same in English', (tester) async {
    await pumpMoonlight(tester, language: 'en');
    containerOf(tester)
        .read(routerProvider)
        .go('/doctors?region=$_emptyRegion');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'There are no doctors in this region. Try another region, or see all regions.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('region-any-empty')), findsOneWidget);
  });
}

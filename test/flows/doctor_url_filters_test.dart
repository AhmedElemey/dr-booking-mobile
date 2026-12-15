import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// A link carries the search the patient was looking at, so every filter the
/// screen writes into the address bar has to be read back out of it. The
/// insurer was written but never read, so a shared link to a filtered search
/// arrived with no insurer selected.
void main() {
  testWidgets('a link with an insurer opens the search filtered by it', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(insurance: true))],
    );
    containerOf(tester)
        .read(routerProvider)
        .go('/doctors?insuranceProviderId=ins-bupa');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('insuranceChip')), findsOneWidget);
    expect(find.text('Bupa Egypt'), findsOneWidget);
  });

  testWidgets('a link without an insurer opens an unfiltered search', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(insurance: true))],
    );
    containerOf(tester).read(routerProvider).go('/doctors');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('insuranceChip')), findsNothing);
  });
}

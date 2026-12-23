import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

// B17: the list is the patient's own, so its entry follows the account and not
// a clinic's switch.
void main() {
  test('favourites are on by default, and the page needs an account', () {
    expect(Brand.defaultFeatures.favoriteDoctors, isTrue);
    expect(requiresAuth('/favorites'), isTrue);
  });

  testWidgets('a guest sees no favourites entry in settings', (tester) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settingsSignIn')), findsOneWidget);
    expect(find.byKey(const Key('openFavorites')), findsNothing);
  });

  testWidgets('a signed-in patient sees it, even with the platform value off', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(favoriteDoctors: false))],
    );
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    final entry = find.byKey(const Key('openFavorites'));
    await tester.scrollUntilVisible(
      entry,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(entry, findsOneWidget);
  });
}

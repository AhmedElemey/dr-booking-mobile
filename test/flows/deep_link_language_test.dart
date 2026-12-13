import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

/// The address a browser would show for the screen the patient is on.
String _address(WidgetTester tester) {
  final router = containerOf(tester).read(routerProvider);
  final information = router.routeInformationParser.restoreRouteInformation(
    router.routerDelegate.currentConfiguration,
  );
  return information!.uri.toString();
}

void main() {
  testWidgets(
    'a shared appointment link survives the first-launch language step',
    (tester) async {
      await pumpMoonlight(tester, language: null, phase2: true);
      expect(find.byKey(const Key('chooseArabic')), findsOneWidget);

      // The patient opens the link a clinic sent them, before picking a language.
      containerOf(tester).read(routerProvider).go('/appointments/apt-1');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chooseArabic')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chooseArabic')));
      await tester.pumpAndSettle();

      // The language step hands over to sign-in, keeping the link, instead of
      // dropping the patient on the home screen.
      expect(find.byKey(const Key('phoneField')), findsOneWidget);
      await signInViaUi(tester);
      await tester.pumpAndSettle();

      expect(_address(tester), startsWith('/appointments/apt-1'));
    },
  );
}

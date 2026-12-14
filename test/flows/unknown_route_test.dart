import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('an unknown address shows the app\'s own not-found screen', (
    tester,
  ) async {
    await pumpMoonlight(tester);

    // The address a patient can reach from a mistyped or dead link.
    containerOf(tester).read(routerProvider).go('/no-such-screen');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('notFoundScreen')), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    // Nothing from the router's debug page: no exception class, no route text.
    expect(find.textContaining('GoException'), findsNothing);
    expect(find.textContaining('no routes for location'), findsNothing);

    // ...and it offers a way home.
    await tester.tap(find.byKey(const Key('notFoundHome')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notFoundScreen')), findsNothing);
    expect(find.byKey(const Key('allDoctors')), findsOneWidget);
  });

  testWidgets('the not-found screen speaks the app\'s language', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar');

    containerOf(tester).read(routerProvider).go('/no-such-screen');
    await tester.pumpAndSettle();

    expect(find.text('الصفحة غير موجودة'), findsOneWidget);
    expect(find.text('Page not found'), findsNothing);
    expect(find.byKey(const Key('notFoundHome')), findsOneWidget);
  });
}

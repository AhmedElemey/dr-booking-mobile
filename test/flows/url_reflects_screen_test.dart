import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

/// The address a browser would show for the screen the patient is on: the URL
/// the router reports for the current stack.
String _address(WidgetTester tester) {
  final router = containerOf(tester).read(routerProvider);
  final information = router.routeInformationParser.restoreRouteInformation(
    router.routerDelegate.currentConfiguration,
  );
  return information!.uri.toString();
}

void main() {
  testWidgets('a screen opened on top puts its own address in the bar', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    expect(_address(tester), '/');

    await tester.tap(find.byKey(const Key('allDoctors')));
    await tester.pumpAndSettle();
    expect(_address(tester), startsWith('/doctors'));
    expect(_address(tester), isNot('/'));

    await tester.tap(find.text('Dr. Karim Adel').first);
    await tester.pumpAndSettle();
    expect(_address(tester), startsWith('/doctors/'));
    expect(_address(tester), isNot('/doctors'));
  });
}

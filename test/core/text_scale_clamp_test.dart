import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/app.dart';

import '../support/pump_app.dart';

/// A phone set to a very large system text size used to push the fixed-height
/// strips, cards and headers past their boxes. The app now caps the scale at
/// [maxTextScale] once, at the root.
void main() {
  double scaleInside(WidgetTester tester) {
    final context = tester.element(find.byType(Scaffold).first);
    return MediaQuery.textScalerOf(context).scale(10) / 10;
  }

  testWidgets('a 2.5x system text size is drawn at 1.6x', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpMoonlight(tester);

    expect(scaleInside(tester), maxTextScale);
  });

  testWidgets('a phone set smaller than the default is left alone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 0.85;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpMoonlight(tester);

    expect(scaleInside(tester), closeTo(0.85, 0.001));
  });

  testWidgets('the default and 1.3x sizes are left alone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpMoonlight(tester);

    expect(scaleInside(tester), closeTo(1.3, 0.001));
  });
}

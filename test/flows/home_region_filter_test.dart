import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('the home region picker lists the regions the API returns', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar');
    await tester.tap(find.byKey(const Key('regionSelector')));
    await tester.pumpAndSettle();
    expect(find.text('القاهرة'), findsWidgets);
  });
}

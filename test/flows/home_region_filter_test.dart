import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets(
    'the home region picker lists every governorate of the place list',
    (tester) async {
      await pumpMoonlight(tester, language: 'ar');
      await tester.tap(find.byKey(const Key('regionSelector')));
      await tester.pumpAndSettle();
      expect(find.text('القاهرة'), findsWidgets);
      // A governorate with no clinic yet is still a choice: the picker is the platform's place
      // list, not the towns a clinic happens to sit in.
      expect(find.text('الدقهلية'), findsOneWidget);
    },
  );

  testWidgets('the area picker lists every town of the chosen governorate', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar');
    await tester.tap(find.byKey(const Key('regionSelector')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick-Cairo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('citySelector')));
    await tester.pumpAndSettle();
    // The mock clinic sits in Cairo alone; the picker still offers the governorate's towns.
    expect(find.text('مدينة نصر'), findsOneWidget);
  });
}

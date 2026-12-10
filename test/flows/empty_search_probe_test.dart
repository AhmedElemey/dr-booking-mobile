import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets(
    'unmatched search from home shows the empty doctor and clinic states',
    (tester) async {
      await pumpMoonlight(tester);
      await tester.enterText(
        find.byKey(const Key('searchField')),
        'REGNOSEARCHRESULTZZZ',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('No dentists match your search.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.apartment_outlined));
      await tester.pumpAndSettle();
      expect(
        find.text('No results. Try another area or specialty.'),
        findsOneWidget,
      );
    },
  );
}

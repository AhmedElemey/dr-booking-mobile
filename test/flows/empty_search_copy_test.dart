import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  for (final (language, label) in [
    ('en', 'No doctors match your search.'),
    ('ar', 'لا يوجد أطباء مطابقون لبحثك.'),
  ]) {
    testWidgets('unmatched search uses generic doctor wording in $language', (
      tester,
    ) async {
      await pumpMoonlight(tester, language: language);
      await tester.enterText(
        find.byKey(const Key('searchField')),
        'REGNOSEARCHRESULTZZZ',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.text('No dentists match your search.'), findsNothing);
    });
  }
}

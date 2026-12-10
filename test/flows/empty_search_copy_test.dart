import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  for (final (language, heading, browse, label) in [
    ('en', 'Doctors', 'All doctors', 'No doctors match your search.'),
    ('ar', 'الأطباء', 'كل الأطباء', 'لا يوجد أطباء مطابقون لبحثك.'),
  ]) {
    testWidgets('unmatched search uses generic doctor wording in $language', (
      tester,
    ) async {
      await pumpMoonlight(tester, language: language);
      expect(find.byTooltip(browse), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('searchField')),
        'REGNOSEARCHRESULTZZZ',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.widgetWithText(AppBar, heading), findsOneWidget);
    });
  }
}

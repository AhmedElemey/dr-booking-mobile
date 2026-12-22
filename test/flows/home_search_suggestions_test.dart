import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('typing offers the doctors the API matches', (tester) async {
    await pumpMoonlight(tester, language: 'ar');
    await tester.enterText(find.byKey(const Key('searchField')), 'منى');
    // The text reaches the field on the next frame, and the pause starts after
    // it: one pump to deliver the text, one to pass the pause.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion-doc-1')), findsOneWidget);
  });

  testWidgets('a tap off the search field puts the keyboard away', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar');
    await tester.tap(find.byKey(const Key('searchField')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('كل التخصصات'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });
}

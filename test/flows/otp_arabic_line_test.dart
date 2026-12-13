import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// QA P-04, the last two bits of it. In Arabic the code sentence printed a gap
/// between the number and its full stop, and the message under the field asked
/// for "6" in Latin digits while the sentence above it used ٦.
void main() {
  Future<void> openCodeStep(
    WidgetTester tester, {
    required String language,
  }) async {
    await pumpMoonlight(tester, language: language);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phoneField')), '01000000002');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsOneWidget);
  }

  testWidgets(
    'the Arabic sentence ends on the number, with no full stop to space away',
    (tester) async {
      await openCodeStep(tester, language: 'ar');

      final line = tester.widget<Text>(find.byKey(const Key('otpPhoneLine')));
      final data = line.data!;

      // The number is one left-to-right run (isolated, U+2066 … U+2069) and the
      // sentence ends on it: a full stop right after an embedded run is drawn a
      // space away from the number, so the Arabic copy carries none.
      expect(data, contains('\u2066'));
      expect(data.trimRight().endsWith('\u2069'), isTrue);
      expect(data, isNot(contains('\u2069.')));
    },
  );

  testWidgets('the Arabic refusal asks for Arabic digits, like the sentence', (
    tester,
  ) async {
    await openCodeStep(tester, language: 'ar');

    await tester.tap(find.byKey(const Key('verifyCode')));
    await pumpUi(tester);

    final message = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.contains('أدخل الرمز'), orElse: () => '');
    expect(message, contains('٦'));
    expect(message, isNot(contains('6')));
  });
}

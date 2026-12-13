import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/format/arabic_digits.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

Future<void> _toConfirm(WidgetTester tester) async {
  containerOf(tester).read(routerProvider).go('/doctors');
  await tester.pumpAndSettle();
  await tester.tap(find.text('د. منى حسن'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
}

void main() {
  // main.dart does this before the app starts; the Arabic digits depend on it.
  setUpAll(useArabicIndicDigits);

  testWidgets('the membership counter uses Arabic digits in the Arabic UI', (
    tester,
  ) async {
    await pumpMoonlight(tester, language: 'ar', phase2: true);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('useInsurance')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('useInsurance')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('memberNumberField')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    // The counter next to the membership field reads like the note counter
    // beside it, not "0 / 100" in Latin digits.
    expect(find.text('٠ / ١٠٠'), findsOneWidget);
    expect(find.text('0 / 100'), findsNothing);
  });
}

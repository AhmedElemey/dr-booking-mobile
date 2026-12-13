import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

Future<void> _signIn(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
}

Future<void> _toConfirm(WidgetTester tester) async {
  containerOf(tester).read(routerProvider).go('/doctors');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a name typed after the "name required" error clears it', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await _signIn(tester);
    await _toConfirm(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('addMemberChip')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('addMemberChip')));
    await tester.pumpAndSettle();

    // Saving with an empty name says the name is missing...
    await tester.tap(find.byKey(const Key('saveFamilyMember')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('familyError')), findsOneWidget);

    // ...and typing the name has to take that message away with it.
    await tester.enterText(
      find.byKey(const Key('familyNameField')),
      'نور عبد الرحمن السيد',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('familyError')), findsNothing);
  });
}

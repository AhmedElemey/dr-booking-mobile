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

/// Opens the add-a-family-member form from the booking confirm screen, the
/// way the patient reaches it.
Future<void> _openAddMember(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('addMemberChip')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(const Key('addMemberChip')));
  await tester.pumpAndSettle();
}

Future<void> _saveName(WidgetTester tester, String name) async {
  await tester.enterText(find.byKey(const Key('familyNameField')), name);
  await tester.tap(find.byKey(const Key('saveFamilyMember')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a family member named "12345" is refused, not saved', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await _signIn(tester);
    await _toConfirm(tester);
    await _openAddMember(tester);

    await _saveName(tester, '12345');

    // The form stays open and says why, in the same place as its other error.
    expect(find.byKey(const Key('familyNameField')), findsOneWidget);
    expect(find.byKey(const Key('familyError')), findsOneWidget);
    expect(find.text("A name can't be only numbers."), findsOneWidget);
    // Nothing was added: the picker has no member called "12345".
    expect(find.text('12345 (Child)'), findsNothing);
  });

  testWidgets('a name in Arabic-Indic digits is refused too', (tester) async {
    await pumpMoonlight(tester, phase2: true);
    await _signIn(tester);
    await _toConfirm(tester);
    await _openAddMember(tester);

    await _saveName(tester, '١٢٣٤٥');

    expect(find.byKey(const Key('familyError')), findsOneWidget);
    expect(find.text("A name can't be only numbers."), findsOneWidget);
  });

  testWidgets('a real name still saves, so the rule blocks numbers only', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await _signIn(tester);
    await _toConfirm(tester);
    await _openAddMember(tester);

    await _saveName(tester, 'نور عبد الرحمن');

    // Saved and shown as a member: the form closed, the picker has the chip.
    expect(find.byKey(const Key('familyNameField')), findsNothing);
    expect(find.text('نور عبد الرحمن (Child)'), findsOneWidget);
  });
}

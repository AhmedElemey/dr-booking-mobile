import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await pumpMoonlight(tester);
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('editName')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an empty name is refused with the field message, not silently', (
    tester,
  ) async {
    await _openSettings(tester);

    await tester.enterText(find.byKey(const Key('editNameField')), '');
    await tester.tap(find.byKey(const Key('saveEditedName')));
    await tester.pumpAndSettle();

    // The dialog stays open and the field says why nothing was saved.
    expect(find.byKey(const Key('editNameField')), findsOneWidget);
    expect(find.text('Please enter your name.'), findsOneWidget);
  });

  testWidgets('a name of spaces only is refused the same way', (tester) async {
    await _openSettings(tester);

    await tester.enterText(find.byKey(const Key('editNameField')), '    ');
    await tester.tap(find.byKey(const Key('saveEditedName')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editNameField')), findsOneWidget);
    expect(find.text('Please enter your name.'), findsOneWidget);
  });

  testWidgets('a name of digits only is refused the way the family form does', (
    tester,
  ) async {
    await _openSettings(tester);

    await tester.enterText(
      find.byKey(const Key('editNameField')),
      '١٢٣٤٥٦',
    );
    await tester.tap(find.byKey(const Key('saveEditedName')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editNameField')), findsOneWidget);
    expect(find.text("A name can't be only numbers."), findsOneWidget);
  });

  testWidgets('the message clears as soon as a usable name is typed', (
    tester,
  ) async {
    await _openSettings(tester);

    await tester.enterText(find.byKey(const Key('editNameField')), '');
    await tester.tap(find.byKey(const Key('saveEditedName')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('editNameField')),
      'Nour Samir',
    );
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name.'), findsNothing);

    await tester.tap(find.byKey(const Key('saveEditedName')));
    await pumpUi(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editNameField')), findsNothing);
    expect(find.text('Nour Samir'), findsOneWidget);
  });
}

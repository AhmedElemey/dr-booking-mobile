import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// Opens Settings with every phase 2 section on, signed in as the demo patient.
Future<void> _openSettings(
  WidgetTester tester, {
  String language = 'en',
  Size logical = const Size(390, 813),
}) async {
  await pumpMoonlight(tester, language: language, phase2: true);
  tester.view.physicalSize = Size(logical.width * 2, logical.height * 2);
  tester.view.devicePixelRatio = 2;
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Delete account is on screen in English without scrolling', (
    tester,
  ) async {
    await _openSettings(tester);

    final delete = find.byKey(const Key('deleteAccount'));
    expect(delete, findsOneWidget);
    // On screen and tappable where it is drawn: nothing has been scrolled yet.
    expect(delete.hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('logout')).hitTestable(), findsOneWidget);
  });

  testWidgets('Delete account is on screen in English at desktop width', (
    tester,
  ) async {
    await _openSettings(tester, logical: const Size(1500, 843));

    final delete = find.byKey(const Key('deleteAccount'));
    expect(delete, findsOneWidget);
    expect(delete.hitTestable(), findsOneWidget);
  });

  testWidgets('Delete account is on screen in Arabic too', (tester) async {
    await _openSettings(tester, language: 'ar');

    final delete = find.byKey(const Key('deleteAccount'));
    expect(delete, findsOneWidget);
    expect(delete.hitTestable(), findsOneWidget);
  });

  testWidgets('the pinned row still deletes the account', (tester) async {
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('deleteAccount')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirmDeleteAccount')), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancelDeleteAccount')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deleteAccount')), findsOneWidget);
  });
}

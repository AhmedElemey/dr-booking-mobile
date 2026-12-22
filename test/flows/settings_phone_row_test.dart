import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/format/phone_format.dart';

import '../support/pump_app.dart';

/// The patient's own number on the settings page: grouped the Egyptian way,
/// kept in reading order, and sitting where the other rows of the card sit
/// instead of flying to the opposite edge.
const _grouped = '+20 101 234 5678';
const _isolated = '\u2066$_grouped\u2069';

Future<void> _openSettings(
  WidgetTester tester, {
  String language = 'ar',
}) async {
  await pumpMoonlight(tester, language: language);
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

double _logicalWidth(WidgetTester tester) =>
    tester.view.physicalSize.width / tester.view.devicePixelRatio;

void main() {
  testWidgets('in Arabic the number is grouped and stays on the right, '
      'where the other rows sit', (tester) async {
    await _openSettings(tester);

    final number = find.text(_isolated);
    expect(number, findsOneWidget);
    // The raw digits are gone: nothing prints +201012345678 any more.
    expect(find.text('+201012345678'), findsNothing);

    final rect = tester.getRect(number);
    expect(rect.right, greaterThan(_logicalWidth(tester) / 2));

    // The support row's number is the same shape: right side, reading order kept.
    await tester.scrollUntilVisible(
      find.byKey(const Key('openSupport')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final support = find.text(isolateLtr('+20 101 981 6854'));
    expect(support, findsOneWidget);
    expect(
      tester.getRect(support).right,
      greaterThan(_logicalWidth(tester) / 2),
    );
  });

  testWidgets('in English the number is grouped and sits on the left', (
    tester,
  ) async {
    await _openSettings(tester, language: 'en');

    final number = find.text(_isolated);
    expect(number, findsOneWidget);
    expect(find.text('+201012345678'), findsNothing);

    final rect = tester.getRect(number);
    expect(rect.left, lessThan(_logicalWidth(tester) / 2));
  });
}

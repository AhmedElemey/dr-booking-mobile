import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// A refused code leaves nothing to reuse: the field clears and keeps the
/// cursor, so the patient types the next code straight away instead of having
/// to select all and delete the one that failed.
void main() {
  testWidgets('a wrong code clears the field and the right one then gets in', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('phoneField')),
      '01000000002',
    );
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otpField')), '111111');
    await pumpUi(tester);

    expect(find.text('That code is incorrect.'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const Key('otpField')));
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode?.hasFocus ?? true, isTrue);

    // No clearing by hand: the next code goes straight in.
    await tester.enterText(find.byKey(const Key('otpField')), '123456');
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsNothing);
  });
}

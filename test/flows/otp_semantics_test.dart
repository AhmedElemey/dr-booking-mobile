import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The six boxes on the code screen are decoration. They used to sit in the
/// semantics tree as six single-digit nodes, which a screen reader reads out as
/// stray numbers and which, on web with the accessibility tree on, steals the
/// field's focus at the fourth character so a hand-typed code never completes.
void main() {
  testWidgets('six typed digits land and the boxes stay out of semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('phoneField')),
      '01000000001',
    );
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    // One digit at a time, the way a patient types it.
    for (final digit in ['1', '2', '3', '4', '5']) {
      final field = tester.widget<TextField>(find.byKey(const Key('otpField')));
      await tester.enterText(
        find.byKey(const Key('otpField')),
        field.controller!.text + digit,
      );
      await tester.pump();
    }

    final field = tester.widget<TextField>(find.byKey(const Key('otpField')));
    expect(field.controller!.text, '12345');
    // The digits are drawn in the boxes, but not announced as six nodes.
    expect(find.bySemanticsLabel('1'), findsNothing);
    expect(find.bySemanticsLabel('2'), findsNothing);

    // The sixth digit still reaches the field and verifies by itself.
    await tester.enterText(find.byKey(const Key('otpField')), '123456');
    await pumpUi(tester);
    expect(find.byKey(const Key('otpField')), findsNothing);
    handle.dispose();
  });
}

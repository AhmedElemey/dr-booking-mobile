import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The booking header draws a 4dp progress bar for the step. It is decoration:
/// the step is already written beside the doctor's name, and the bar used to
/// reach a screen reader as a bare percentage ("67") with nothing to say what
/// it measured.
void main() {
  testWidgets('the step bar is not announced as a bare percentage', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpMoonlight(tester, language: 'en');
    await tester.tap(find.byKey(const Key('specialty-sp-general')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bookAppointment')));
    await tester.pumpAndSettle();

    // The bar is still drawn...
    expect(find.byKey(const Key('stepProgress')), findsOneWidget);
    // ...and the step is still spoken.
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
    // ...but it no longer carries a percentage of its own.
    final node = tester.getSemantics(find.byKey(const Key('stepProgress')));
    expect(
      node.value,
      isEmpty,
      reason: 'the bar must not announce a bare "67" of nothing in particular',
    );
    handle.dispose();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The clinic card on an in-person appointment shows Call clinic and
/// Directions side by side. On a 320px phone the Directions label used to
/// break mid-word into "Direction" and "s", so the label is fitted to one
/// line instead. A video visit does not happen at the clinic, so it offers
/// Call clinic alone.
void main() {
  testWidgets('the Directions label is fitted instead of wrapping', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    // apt-1, an in-person check-up: the visit happens at the clinic.
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('getDirections')), findsOneWidget);
    final label = find.text('Directions');
    final boxes = find.ancestor(of: label, matching: find.byType(FittedBox));
    final fitted = tester.widget<FittedBox>(boxes.first);
    expect(fitted.fit, BoxFit.scaleDown);
    // A single line is about 20px; a wrapped label is about 40.
    expect(tester.getSize(label).height, lessThan(30));
  });

  testWidgets('a video visit keeps Call clinic and offers no Directions', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    // apt-2 is the seeded video consultation.
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('getDirections')), findsNothing);
    expect(find.text('Directions'), findsNothing);
    expect(find.byKey(const Key('callClinic')), findsOneWidget);
  });
}

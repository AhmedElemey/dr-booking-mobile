import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The clinic card on an appointment shows Call clinic and Directions side by
/// side. On a 320px phone the Directions label used to break mid-word.
void main() {
  testWidgets('the Directions label stays on one line at 320px', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    // A 320 logical-pixel phone, the narrowest screen the app supports.
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.tap(find.text('Dr. Karim Adel'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('getDirections')), findsOneWidget);
    final label = find.text('Directions');
    expect(label, findsOneWidget);
    // One line is about 20px at this text size; a wrapped label is about 40.
    expect(tester.getSize(label).height, lessThan(30));
  });
}

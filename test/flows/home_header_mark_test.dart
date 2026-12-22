import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The tile at the start of the home header carries the app's own mark, the
/// same artwork as the installed launcher icon, in the place of the drawn
/// shield it used to show.
void main() {
  testWidgets('the home header shows the app mark, not a drawn shield', (
    tester,
  ) async {
    await pumpMoonlight(tester);

    final mark = find.byKey(const Key('brandMark'));
    expect(mark, findsOneWidget);

    final image = tester.widget<Image>(mark);
    expect((image.image as AssetImage).assetName, 'assets/brand/app_icon.png');
    // The tile keeps the size and the rounded container it had.
    expect(tester.getSize(mark), const Size(40, 40));

    // The shield that used to sit there is gone from the header.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.health_and_safety_outlined),
      ),
      findsNothing,
    );
  });
}

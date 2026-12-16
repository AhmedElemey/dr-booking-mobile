import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The specialty strip on the home screen is a 48dp tile plus two lines of
/// label. It used to be pinned to 92dp, so a phone whose system text size is
/// larger than the default overflowed the box and clipped the labels.
Future<void> _homeAt(
  WidgetTester tester, {
  required double scale,
  required Size size,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await pumpMoonlight(tester);
  // pumpMoonlight sets its own phone size; this test needs the given one.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2;
  await tester.pumpAndSettle();
  // At a larger text size the strip sits below the fold, and a ListView only
  // builds what is visible: scroll it into view before judging its layout.
  await tester.scrollUntilVisible(
    find.byKey(const Key('specialty-sp-general')),
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  const phones = {'320dp': Size(640, 1136), '390dp': Size(780, 1688)};

  for (final entry in phones.entries) {
    for (final scale in [1.3, 1.6, 2.0]) {
      testWidgets(
        'the specialty strip holds a ${scale}x text at ${entry.key}',
        (tester) async {
          await _homeAt(tester, scale: scale, size: entry.value);

          expect(
            tester.takeException(),
            isNull,
            reason:
                'the home strip must not overflow at ${scale}x on ${entry.key}',
          );
          expect(find.byKey(const Key('specialty-sp-general')), findsOneWidget);
        },
      );
    }
  }

  testWidgets('the strip keeps its height at the default text size', (
    tester,
  ) async {
    await _homeAt(tester, scale: 1.0, size: const Size(640, 1136));
    final box = tester.getSize(
      find
          .ancestor(
            of: find.byKey(const Key('specialty-sp-general')),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(box.height, 92);
  });
}

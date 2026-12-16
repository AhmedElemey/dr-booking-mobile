import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

/// The two home filters sat side by side and shared the width, so on a 320dp
/// phone their labels were cut off with an ellipsis («كل ا...» for both, «All
/// s...» and «All r...» in English) and the two filters read the same. They now
/// keep the row while both labels fit and stack, each at full width, when they
/// do not.
Future<void> _homeAt(
  WidgetTester tester, {
  required double scale,
  required Size size,
  String language = 'ar',
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await pumpMoonlight(tester, language: language);
  // pumpMoonlight sets its own phone size; this test needs this one.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2;
  await tester.pumpAndSettle();
}

/// Whether the filter's label was cut off with an ellipsis.
bool _labelClipped(WidgetTester tester, String selectorKey) {
  final label = find.descendant(
    of: find.byKey(Key(selectorKey)),
    matching: find.byType(Text),
  );
  expect(label, findsOneWidget, reason: '$selectorKey shows one label');
  return tester.renderObject<RenderParagraph>(label).didExceedMaxLines;
}

void main() {
  // The default test font draws every glyph as a square, which is much wider
  // than Cairo; the app's real font is what decides whether a label fits.
  setUpAll(() async {
    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
  });

  testWidgets('both home filters read in full at 1.6x on a 320dp phone', (
    tester,
  ) async {
    await _homeAt(tester, scale: 1.6, size: const Size(640, 1136));

    expect(
      _labelClipped(tester, 'specialtySelector'),
      isFalse,
      reason: '«كل التخصصات» must not be cut to «كل ا...»',
    );
    expect(
      _labelClipped(tester, 'regionSelector'),
      isFalse,
      reason: '«كل المناطق» must not be cut to «كل ا...»',
    );
    expect(find.text('كل التخصصات'), findsOneWidget);
    expect(find.text('كل المناطق'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('regionSelector'))).dy,
      isNot(tester.getTopLeft(find.byKey(const Key('specialtySelector'))).dy),
      reason: 'the two filters stack once they stop fitting on one row',
    );
  });

  testWidgets('the filters keep their row where the labels fit', (
    tester,
  ) async {
    await _homeAt(
      tester,
      scale: 1.0,
      size: const Size(1200, 2000),
      language: 'en',
    );

    final specialty = tester.getTopLeft(
      find.byKey(const Key('specialtySelector')),
    );
    final region = tester.getTopLeft(find.byKey(const Key('regionSelector')));
    expect(
      region.dy,
      specialty.dy,
      reason: 'a wide screen keeps the two filters on one row',
    );
    expect(_labelClipped(tester, 'specialtySelector'), isFalse);
    expect(_labelClipped(tester, 'regionSelector'), isFalse);
  });
}

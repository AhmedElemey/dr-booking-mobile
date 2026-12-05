// Renders the real screens against the mock API and saves PNGs, for the
// before/after audit in audit/mobile-design-v3/. Skipped unless SHOT_DIR is set:
//
//   flutter test test/screenshots --dart-define=SHOT_DIR=/tmp/shots \
//     --dart-define=SHOT_PREFIX=after
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:moonlight/app.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/format/arabic_digits.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart' show pumpUi, signInViaUi;

const _dir = String.fromEnvironment('SHOT_DIR');
const _prefix = String.fromEnvironment('SHOT_PREFIX', defaultValue: 'after');
const _fontDir = String.fromEnvironment('FONT_DIR');

Future<void> _loadFonts(String lang) async {
  useArabicIndicDigits();
  WidgetsApp.debugAllowBannerOverride = false;
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('$_fontDir/MaterialIcons-Regular.otf'));
  await icons.load();
  if (_prefix == 'after') {
    final cairo = FontLoader('Cairo')..addFont(read('assets/fonts/Cairo.ttf'));
    await cairo.load();
  } else {
    // The app before the redesign used the platform font: Roboto for Latin and
    // Noto Sans Arabic for Arabic.
    final roboto = FontLoader('Roboto');
    if (lang == 'ar') {
      roboto
        ..addFont(read('$_fontDir/NotoSansArabic-Regular.ttf'))
        ..addFont(read('$_fontDir/NotoSansArabic-Bold.ttf'));
    } else {
      roboto
        ..addFont(read('$_fontDir/Roboto-Regular.ttf'))
        ..addFont(read('$_fontDir/Roboto-Bold.ttf'));
    }
    await roboto.load();
  }
}

Future<void> _shot(
  WidgetTester tester,
  GlobalKey key,
  String lang,
  String name,
) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$_prefix-$lang-$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

Future<void> _pumpApp(
  WidgetTester tester,
  GlobalKey key,
  String lang, {
  bool phase2 = false,
  double height = 1688,
}) async {
  tester.view.physicalSize = Size(780, height);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'language': lang});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        localSettingsProvider.overrideWithValue(LocalSettings(prefs)),
        if (!phase2) featuresOverride((f) => f),
      ],
      child: RepaintBoundary(key: key, child: const MoonlightApp()),
    ),
  );
  await tester.pumpAndSettle();
  if (phase2) {
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }
}

Future<void> _pickSlotAndContinue(WidgetTester tester) async {
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
}

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets('screenshots $lang', (tester) async {
      await _loadFonts(lang);
      final key = GlobalKey();
      await _pumpApp(tester, key, lang);
      await _shot(tester, key, lang, '01-home');

      await tester.tap(find.byKey(const Key('allDoctors')));
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '02-search-results');

      _router(tester).go('/clinics/nile-smile');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '03-clinic');

      _router(tester).go('/doctors/mona-hassan');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '04-doctor-profile');

      await tester.tap(find.byKey(const Key('bookAppointment')));
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '05-slots');

      await _pickSlotAndContinue(tester);
      await _shot(tester, key, lang, '06-confirm-guest');

      await tester.tap(find.byKey(const Key('confirmBooking')));
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '09-login');

      await tester.enterText(
        find.byKey(const Key('phoneField')),
        '01012345678',
      );
      await tester.tap(find.byKey(const Key('sendCode')));
      await pumpUi(tester);
      await _shot(tester, key, lang, '10-otp');
      await tester.enterText(find.byKey(const Key('otpField')), '123456');
      await pumpUi(tester);
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '06-confirm');

      await tester.tap(find.byKey(const Key('confirmBooking')));
      await tester.pumpAndSettle();

      _router(tester).go('/appointments');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '07-my-appointments');

      _router(tester).go('/');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '01-home-signed-in');

      // Third active booking at the clinic: the limit is reached.
      _router(tester).go('/doctors/mona-hassan/slots');
      await tester.pumpAndSettle();
      await _pickSlotAndContinue(tester);
      await _shot(tester, key, lang, '08-booking-limit');

      _router(tester).go('/settings');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '11-settings');
    }, skip: _dir.isEmpty);
  }
  for (final lang in ['ar', 'en']) {
    // Every feature switch on, a taller screen: settings entries, the family
    // picker on confirm, ratings on the doctor card, the clinic page signed in.
    testWidgets('screenshots with all features $lang', (tester) async {
      await _loadFonts(lang);
      final key = GlobalKey();
      await _pumpApp(tester, key, lang, phase2: true, height: 2600);
      _router(tester).go('/login');
      await tester.pumpAndSettle();
      await signInViaUi(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      _router(tester).go('/doctors');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '12-results-all-features');

      _router(tester).go('/clinics/nile-smile');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '13-clinic-signed-in');

      _router(tester).go('/settings');
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '14-settings-all-features');

      _router(tester).go('/doctors/mona-hassan/slots');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ChoiceChip).first);
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '15-slots-picked');
      await tester.tap(find.byKey(const Key('continueToConfirm')));
      await tester.pumpAndSettle();
      await _shot(tester, key, lang, '16-confirm-family');
    }, skip: _dir.isEmpty || _prefix == 'before');
  }
}

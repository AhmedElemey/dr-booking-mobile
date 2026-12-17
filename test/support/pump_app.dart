import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/app.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/mock/mock_api_adapter.dart';
import 'package:moonlight/core/network/dio_provider.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixed_features.dart';

/// Runs the whole app against the in-app mock API, on a phone-sized screen.
/// [language] is the saved choice (null = first launch).
Future<void> pumpMoonlight(
  WidgetTester tester, {
  String? language = 'en',
  List<Override> overrides = const [],
  bool phase2 = false,
  Env env = Env.mock,

  /// Pin a clinic's own answer to the platform one; a test about a clinic
  /// override passes false and overrides clinicFeaturesProvider itself.
  bool pinClinicFeatures = true,
}) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({'language': ?language});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(env),
        localSettingsProvider.overrideWithValue(LocalSettings(prefs)),
        // The mock API serves all 13 phase 2 features on; most tests want the
        // clinic's defaults (all off) unless they ask for [phase2].
        ...overrides,
        if (!phase2 &&
            !overrides.any((o) => '$o'.contains('FeaturesController')))
          featuresOverride((f) => f),
        // A screen that asks its own clinic gets whatever this test pinned for the
        // platform, so the clinic call never overrides the switches under test.
        if (pinClinicFeatures)
          clinicFeaturesProvider.overrideWith(
            (ref, clinicId) async => ref.watch(featuresProvider),
          ),
      ],
      child: const MoonlightApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (phase2) {
    // The switches arrive from the mock API after the first frame.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }
}

/// Advances time in small steps. `pumpAndSettle` cannot be used while the OTP
/// screen's resend countdown is running, since it never stops scheduling frames.
Future<void> pumpUi(WidgetTester tester, {int steps = 12}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Logs in through the real screens (any phone, code 123456).
Future<void> signInViaUi(
  WidgetTester tester, {
  String phone = '01012345678',
}) async {
  await tester.enterText(find.byKey(const Key('phoneField')), phone);
  await tester.tap(find.byKey(const Key('sendCode')));
  await pumpUi(tester);
  await tester.enterText(find.byKey(const Key('otpField')), '123456');
  await pumpUi(tester);
  await tester.pumpAndSettle();
}

/// The container behind the running app, for reaching providers in tests.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MoonlightApp)));

/// The in-app backend behind the running app, for staging what another party
/// (the clinic's dashboard) does to the patient's data.
MockApiAdapter mockApiOf(WidgetTester tester) =>
    containerOf(tester).read(dioProvider).httpClientAdapter as MockApiAdapter;

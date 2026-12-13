import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/app.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/storage/local_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// QA DEF-03: reloading the page on the code step dropped the patient back on
/// the number form, with the minute's countdown restarted and no sign that a
/// code had already been sent.
///
/// A reload is a new app over the same device storage, so the test pumps the
/// app twice with the same preferences instead of reusing one widget tree.
Future<void> _pumpApp(WidgetTester tester, SharedPreferences prefs) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        localSettingsProvider.overrideWithValue(LocalSettings(prefs)),
        featuresOverride((f) => f),
      ],
      child: const MoonlightApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a reload on the code step stays on the code step', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final prefs = await SharedPreferences.getInstance();

    await _pumpApp(tester, prefs);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phoneField')), '01012345678');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    // Reload: the widget tree goes away and a new app starts on the same storage.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _pumpApp(tester, prefs);

    expect(find.byKey(const Key('otpField')), findsOneWidget);
    expect(find.byKey(const Key('phoneField')), findsNothing);
    // The code that was just sent is named, so nobody has to guess.
    expect(find.byKey(const Key('otpPhoneLine')), findsOneWidget);
  });

  testWidgets(
    'the countdown after a reload counts from when the code was sent',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'en'});
      final prefs = await SharedPreferences.getInstance();

      await _pumpApp(tester, prefs);
      await tester.tap(find.byIcon(Icons.event_note_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('phoneField')),
        '01012345678',
      );
      await tester.tap(find.byKey(const Key('sendCode')));
      await pumpUi(tester);
      await tester.pumpAndSettle();

      // The code was asked for 90 seconds ago: the minute is over, so asking for
      // another one is allowed straight away instead of "try in one minute".
      await prefs.setInt(
        'pending_otp_at',
        DateTime.now()
            .subtract(const Duration(seconds: 90))
            .millisecondsSinceEpoch,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await _pumpApp(tester, prefs);

      expect(find.byKey(const Key('otpField')), findsOneWidget);
      final resend = find.byKey(const Key('resendCode'));
      expect(resend, findsOneWidget);
      expect(tester.widget<TextButton>(resend).onPressed, isNotNull);
    },
  );

  testWidgets('leaving the code step forgets the code', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final prefs = await SharedPreferences.getInstance();

    await _pumpApp(tester, prefs);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phoneField')), '01012345678');
    await tester.tap(find.byKey(const Key('sendCode')));
    await pumpUi(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('otpField')), findsOneWidget);

    // Back out of the step, then reload: the patient is not dragged back to a
    // code they gave up on.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _pumpApp(tester, prefs);

    expect(find.byKey(const Key('otpField')), findsNothing);
  });
}

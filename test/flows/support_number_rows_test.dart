import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/clinic_config/presentation/feature_unavailable_screen.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:moonlight/core/format/phone_format.dart';

import '../support/pump_app.dart';

/// Records what the app asked the dialer to open.
class _RecordingLauncher extends UrlLauncherPlatform {
  final List<String> opened = [];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

void main() {
  testWidgets('the Settings support row shows the grouped number and dials '
      'the raw digits', (tester) async {
    final launcher = _RecordingLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);

    await pumpMoonlight(tester, language: 'ar', phase2: true);
    tester.view.physicalSize = const Size(780, 1626);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    // The support row sits below the fold on a phone.
    await tester.scrollUntilVisible(
      find.byKey(const Key('openSupport')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(isolateLtr('+20 101 981 6854')), findsOneWidget);
    expect(find.text(Brand.supportPhone), findsNothing);

    await tester.tap(find.byKey(const Key('openSupport')));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['tel:${Brand.supportPhone}']);
  });

  testWidgets('the call-to-change notice dials the raw number it is given', (
    tester,
  ) async {
    final launcher = _RecordingLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: CallToChangeNotice(phone: Brand.supportPhone),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('callToChangeButton')));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['tel:${Brand.supportPhone}']);
  });
}

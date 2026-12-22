import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/presentation/doctor_profile_screen.dart';
import 'package:moonlight/features/doctor/presentation/doctor_providers.dart';
import 'package:moonlight/shared/domain/clinic.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../support/fixed_features.dart';

const _slug = 'dr-test-one';
const _address = '١٢ ميدان التحرير، وسط البلد، القاهرة';

final _doctor = Doctor(
  id: 'doc-test-one',
  slug: _slug,
  name: 'Dr. Test One',
  clinic: const Clinic(
    id: 'clinic-1',
    slug: 'nile-smile',
    name: 'Smile Care Clinic',
    address: _address,
  ),
);

/// Records what the app asked the platform to open.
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

Future<void> _pump(WidgetTester tester, Locale locale, Doctor doctor) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        doctorProvider(_slug).overrideWith((ref) async => doctor),
        featuresProvider.overrideWith(
          () => FixedFeatures(Brand.defaultFeatures),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const DoctorProfileScreen(slug: _slug),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a tap on the clinic address opens it in Google Maps', (
    tester,
  ) async {
    final launcher = _RecordingLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);

    await _pump(tester, const Locale('ar'), _doctor);

    final row = find.byKey(const Key('openClinicMap'));
    expect(row, findsOneWidget);
    expect(find.text(_address), findsOneWidget);

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(launcher.opened, hasLength(1));
    final opened = Uri.parse(launcher.opened.single);
    expect(opened.host, 'www.google.com');
    expect(opened.path, '/maps/search/');
    // The clinic page's Directions button builds the same search: name, address.
    expect(opened.queryParameters['query'], 'Smile Care Clinic, $_address');
  });

  testWidgets('a doctor with no clinic address offers nothing to tap', (
    tester,
  ) async {
    await _pump(
      tester,
      const Locale('ar'),
      const Doctor(id: 'doc-2', slug: _slug, name: 'Dr. No Clinic'),
    );

    expect(find.byKey(const Key('openClinicMap')), findsNothing);
  });
}

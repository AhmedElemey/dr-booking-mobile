import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/presentation/doctor_profile_screen.dart';
import 'package:moonlight/features/doctor/presentation/doctor_providers.dart';

import '../support/fixed_features.dart';

const _slug = 'hidden-price';

/// A doctor who hides his own prices and lists no services at all: the page
/// still has to say where the price is instead of dropping the line.
final _doctor = Doctor(
  id: 'doc-hidden-price',
  slug: _slug,
  name: 'Dr. Hidden Price',
);

Future<void> _pump(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        doctorProvider(_slug).overrideWith((ref) async => _doctor),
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
  testWidgets('a doctor with a hidden price still shows the price line', (
    tester,
  ) async {
    await _pump(tester, const Locale('en'));

    expect(find.text('Dr. Hidden Price'), findsOneWidget);
    expect(find.text('Price at the clinic'), findsOneWidget);
  });

  testWidgets('the hidden-price line reads in Arabic too', (tester) async {
    await _pump(tester, const Locale('ar'));

    expect(find.text('السعر عند العيادة'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/config/clinic_features.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/appointments/presentation/appointment_extras.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';

import '../../support/fixtures.dart';

/// The price card of one visit, with the clinic's switches set by the test.
Future<void> _pumpCard(
  WidgetTester tester, {
  required Map<String, dynamic> json,
  bool onlinePayments = true,
}) async {
  final appointment = Appointment.fromJson(json);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        featuresProvider.overrideWith(
          () => _Fixed(
            Brand.defaultFeatures.copyWith(onlinePayments: onlinePayments),
          ),
        ),
        clinicFeaturesProvider.overrideWith(
          (ref, clinicId) async =>
              Brand.defaultFeatures.copyWith(onlinePayments: onlinePayments),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: PriceCard(appointment: appointment)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Fixed extends FeaturesController {
  _Fixed(this.features);

  final ClinicFeatures features;

  @override
  ClinicFeatures build() => features;

  @override
  Future<void> refresh() async {}
}

void main() {
  // The API leaves the amounts out for a doctor who hides his prices, at every
  // status and paid or not, so the card says where the price is instead of
  // showing nothing.
  testWidgets(
    'a hidden-price visit shows where the price is, never an amount',
    (tester) async {
      await _pumpCard(
        tester,
        json: {...appointmentJson(), 'priceEgp': null, 'totalEgp': null},
      );

      expect(find.byKey(const Key('priceAtClinic')), findsOneWidget);
      expect(find.text('السعر عند العيادة'), findsOneWidget);
      expect(find.text('السعر'), findsNothing);
      expect(find.text('الإجمالي'), findsNothing);
      expect(find.textContaining('جنيه'), findsNothing);
    },
  );

  // A doctor who shows his prices keeps the amounts exactly as before.
  testWidgets('a visible-price visit keeps the price and the total', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      json: {...appointmentJson(), 'priceEgp': 300, 'totalEgp': 300},
    );

    expect(find.text('السعر'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.textContaining('300'), findsWidgets);
    expect(find.byKey(const Key('priceAtClinic')), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// Home, doctors list, first doctor, first slot, then the confirm screen.
Future<void> _toConfirm(WidgetTester tester) async {
  containerOf(tester).read(routerProvider).go('/doctors');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
}

void main() {
  // A clinic override is invisible in the deployment-wide answer, so a screen about
  // one doctor's clinic has to ask that clinic (D-QA-2).
  testWidgets(
    'the clinic turns the visit mode on while the platform has it off',
    (tester) async {
      await pumpMoonlight(
        tester,
        pinClinicFeatures: false,
        overrides: [
          featuresOverride((f) => f.copyWith(videoConsultation: false)),
          clinicFeaturesProvider.overrideWith(
            (ref, clinicId) async =>
                Brand.defaultFeatures.copyWith(videoConsultation: true),
          ),
        ],
      );
      await _toConfirm(tester);

      expect(find.byKey(const Key('visitMode')), findsOneWidget);
    },
  );

  testWidgets('the clinic turns it off while the platform has it on', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      pinClinicFeatures: false,
      overrides: [
        featuresOverride((f) => f.copyWith(videoConsultation: true)),
        clinicFeaturesProvider.overrideWith(
          (ref, clinicId) async =>
              Brand.defaultFeatures.copyWith(videoConsultation: false),
        ),
      ],
    );
    await _toConfirm(tester);

    expect(find.byKey(const Key('visitMode')), findsNothing);
  });
}

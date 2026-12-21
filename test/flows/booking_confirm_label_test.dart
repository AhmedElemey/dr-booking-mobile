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

/// Signs in at the confirm step the way a guest does: the button takes them to
/// the login panel and brings them back, where the label is the booking one.
Future<void> _signInAtConfirm(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('confirmBooking')));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
}

/// The words on the button that books, not the step title above it.
String _confirmLabel(WidgetTester tester) {
  final button = find.byKey(const Key('confirmBooking'));
  final label = find.descendant(of: button, matching: find.byType(Text));
  return tester.widget<Text>(label).data!;
}

void main() {
  // With manualReview off the booking is confirmed at once, so the button
  // confirms it. With it on the booking is a request the clinic answers.
  testWidgets('manualReview off: the button confirms', (tester) async {
    await pumpMoonlight(tester);
    await _toConfirm(tester);
    await _signInAtConfirm(tester);

    expect(_confirmLabel(tester), 'Confirm booking');
  });

  testWidgets('manualReview on: the button sends a request', (tester) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(manualReview: true))],
    );
    await _toConfirm(tester);
    await _signInAtConfirm(tester);

    expect(_confirmLabel(tester), 'Send booking request');
  });

  testWidgets('the clinic answer wins over the deployment', (tester) async {
    await pumpMoonlight(
      tester,
      pinClinicFeatures: false,
      overrides: [
        featuresOverride((f) => f.copyWith(manualReview: false)),
        clinicFeaturesProvider.overrideWith(
          (ref, clinicId) async =>
              Brand.defaultFeatures.copyWith(manualReview: true),
        ),
      ],
    );
    await _toConfirm(tester);
    await _signInAtConfirm(tester);

    expect(_confirmLabel(tester), 'Send booking request');
  });
}

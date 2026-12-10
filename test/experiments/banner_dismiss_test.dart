import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/push/push_service.dart';

import '../support/fake_push.dart';
import '../support/pump_app.dart';

/// Diagnostic: a foreground push banner is a SnackBar. On the emulator it was
/// still on screen 44 minutes later, so this checks whether it clears itself
/// with animations on and with animations off (the emulator runner turns
/// animator_duration_scale to 0, which Flutter reports as disableAnimations).
void main() {
  Future<void> showBanner(WidgetTester tester) async {
    final fake = FakePushService();
    await pumpMoonlight(
      tester,
      overrides: [pushServiceProvider.overrideWithValue(fake)],
    );
    fake.foregroundController.add(
      const ForegroundPush(
        title: 'Appointment confirmed',
        body:
            'Dr Bakly Regression at Test clinic bakly, 2026-12-10 11:00. '
            'Payment at the clinic.',
        appointmentId: 'apt-2',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Appointment confirmed'), findsOneWidget);
  }

  testWidgets('the banner clears itself with animations on', (tester) async {
    await showBanner(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Appointment confirmed'), findsNothing);
  });

  testWidgets('the banner clears itself with animations off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await showBanner(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Appointment confirmed'), findsNothing);
  });
}

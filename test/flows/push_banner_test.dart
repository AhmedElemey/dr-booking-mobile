import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/push/push_service.dart';

import '../support/fake_push.dart';
import '../support/pump_app.dart';

void main() {
  testWidgets(
    'a push banner clears itself even with accessible navigation on',
    (tester) async {
      // With accessible navigation on, Flutter keeps a SnackBar that has an action
      // until the reader dismisses it, which left the confirmation banner over the
      // screen for as long as the app stayed open. The push carries an appointment
      // id, so the banner speaks the app's own localized line rather than the
      // server's title.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final fake = FakePushService();
      await pumpMoonlight(
        tester,
        overrides: [pushServiceProvider.overrideWithValue(fake)],
      );
      fake.foregroundController.add(
        const ForegroundPush(
          title: 'Appointment confirmed',
          body: 'Dr Bakly Regression at Test clinic bakly',
          appointmentId: 'apt-2',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.textContaining('Your appointment was updated.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Your appointment was updated.'),
        findsNothing,
      );
    },
  );

  testWidgets('a push banner without an action still clears', (tester) async {
    final fake = FakePushService();
    await pumpMoonlight(
      tester,
      overrides: [pushServiceProvider.overrideWithValue(fake)],
    );
    fake.foregroundController.add(
      const ForegroundPush(title: 'Reminder', body: 'Your visit is tomorrow'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Reminder'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reminder'), findsNothing);
  });
}

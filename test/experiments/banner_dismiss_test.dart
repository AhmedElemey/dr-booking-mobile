import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/push/push_service.dart';

import '../support/fake_push.dart';
import '../support/pump_app.dart';

/// Diagnostic: a foreground push banner is a SnackBar. On the emulator it was
/// still on screen 44 minutes later. These four probes separate "the messenger
/// never dismisses anything" from "only the push banner sticks".
void main() {
  ScaffoldMessengerState rootMessenger(WidgetTester tester) => tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);

  testWidgets('A: a plain snackbar clears in one jump', (tester) async {
    await pumpMoonlight(tester);
    rootMessenger(tester)
        .showSnackBar(const SnackBar(content: Text('plain banner')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('plain banner'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('plain banner'), findsNothing);
  });

  testWidgets('B: a plain snackbar clears in small steps', (tester) async {
    await pumpMoonlight(tester);
    rootMessenger(tester)
        .showSnackBar(const SnackBar(content: Text('plain banner')));
    await tester.pump();
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('plain banner'), findsNothing);
  });

  testWidgets('C: the push banner clears in small steps', (tester) async {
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
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Appointment confirmed'), findsNothing);
  });

  testWidgets('D: the push banner goes when it is hidden by hand', (
    tester,
  ) async {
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
    expect(find.textContaining('Appointment confirmed'), findsOneWidget);
    rootMessenger(tester).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(find.textContaining('Appointment confirmed'), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('a visit cancelled while the app was away is gone on resume', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);

    expect(find.text('Dr. Karim Adel'), findsOneWidget);

    // The clinic cancels the video visit while the app sits on the list. The
    // list has no reason to know yet, so the stale card stays put.
    final container = containerOf(tester);
    final cancelling = container
        .read(appointmentsRepositoryProvider)
        .cancel('apt-2');
    await pumpUi(tester, steps: 12);
    final cancelled = await cancelling;
    expect(
      cancelled.isRight(),
      isTrue,
      reason: 'the cancel must land: $cancelled',
    );
    await tester.pumpAndSettle();
    expect(find.text('Dr. Karim Adel'), findsOneWidget);

    // Coming back to the app must re-read the list instead of trusting the
    // card it was showing.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpUi(tester, steps: 15);
    await tester.pumpAndSettle();

    expect(find.text('Dr. Karim Adel'), findsNothing);
  });

  testWidgets('a resume with nothing changed keeps the same card on screen', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);

    expect(find.text('Dr. Karim Adel'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpUi(tester, steps: 15);
    await tester.pumpAndSettle();

    expect(find.text('Dr. Karim Adel'), findsOneWidget);
  });
}

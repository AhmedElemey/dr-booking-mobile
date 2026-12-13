import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/shared/widgets/timed_snack_bar.dart';

void main() {
  // QA P-10: the waiting-list confirmation carried an action, and Flutter keeps such a snack bar on screen for as long
  // as the app is open once the reader has accessible navigation on: it was still there five screens later.
  testWidgets('takes a snack bar with an action away after its life', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTimedSnackBar(
                ScaffoldMessenger.of(context),
                SnackBar(
                  // Long enough that the snack bar's own timer cannot be what removes it.
                  duration: const Duration(minutes: 5),
                  content: const Text('You joined the waiting list'),
                  action: SnackBarAction(
                    label: 'Waiting list',
                    onPressed: () {},
                  ),
                ),
                life: const Duration(seconds: 3),
              ),
              child: const Text('join'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('join'));
    await tester.pump();
    expect(find.text('You joined the waiting list'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('You joined the waiting list'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('You joined the waiting list'), findsNothing);
  });
}

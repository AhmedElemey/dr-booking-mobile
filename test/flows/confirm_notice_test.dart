import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';

import '../support/pump_app.dart';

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
  testWidgets('the confirm notice never promises a wait the clinic does not do', (
    tester,
  ) async {
    await pumpMoonlight(tester, phase2: true);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await _toConfirm(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('pendingNotice')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // True whether the clinic confirms at once or reviews the request.
    expect(
      find.text(
        'Pay at the clinic at the time of the visit. '
        'The appointment status shows in My appointments.',
      ),
      findsOneWidget,
    );
    // The old copy promised a confirmation step this clinic does not have.
    expect(
      find.textContaining("waiting for the clinic's confirmation"),
      findsNothing,
    );
  });
}

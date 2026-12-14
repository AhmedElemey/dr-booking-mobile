import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/presentation/appointments_providers.dart';

import '../support/pump_app.dart';

const note =
    'Please book a quiet room away from the waiting area, and call me ten '
    'minutes before the visit because I will be coming from work and I may be '
    'a little late if the traffic is bad.';

void main() {
  testWidgets('the card carries the booking note, clamped to two lines', (
    tester,
  ) async {
    await pumpMoonlight(tester);
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('specialty-sp-general')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Mona Hassan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bookAppointment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ChoiceChip).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('continueToConfirm')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('noteField')), note);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('viewAppointments')));
    await tester.pumpAndSettle();

    // The clinic cancels the visit from its dashboard: it moves to Past, the
    // view that used to drop the note.
    final container = containerOf(tester);
    final upcoming = container
        .read(appointmentListProvider(AppointmentScope.upcoming))
        .value!;
    final booked = upcoming.items.firstWhere(
      (a) => (a.patientNote ?? '').isNotEmpty,
    );
    mockApiOf(tester).clinicCancels(booked.id, reason: 'Clinic closed');
    container.read(appointmentsRevisionProvider.notifier).bump();
    container.read(routerProvider).go('/appointments');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();

    final cardNote = find.byKey(const Key('appointmentNote'));
    await tester.scrollUntilVisible(
      cardNote,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(cardNote, findsWidgets);
    final text = tester.widget<Text>(
      find.descendant(of: cardNote.first, matching: find.byType(Text)),
    );
    expect(text.data, note);
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
  });
}

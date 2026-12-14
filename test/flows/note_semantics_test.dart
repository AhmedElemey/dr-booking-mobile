import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/appointments/data/appointments_repository.dart';
import 'package:moonlight/features/appointments/presentation/appointments_providers.dart';

import '../support/pump_app.dart';

const note =
    'أشعر بألم في الضرس العلوي الأيمن منذ ثلاثة أيام ويظهر الألم أكثر عند شرب '
    'الماء البارد، وأحتاج إلى فحص وتحديد موعد للعلاج، كما أود معرفة تكلفة الحشو '
    'وهل التأمين يغطي جزءا من التكلفة، وأحتاج إلى تقرير مكتوب للشركة';

void main() {
  testWidgets('the note is its own semantics node, with the whole note in it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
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
    final container = containerOf(tester);
    final items = container
        .read(appointmentListProvider(AppointmentScope.upcoming))
        .value!
        .items;
    final booked = items.firstWhere((a) => (a.patientNote ?? '').isNotEmpty);
    container.read(routerProvider).go('/appointments/${booked.id}');
    await tester.pumpAndSettle();

    // One node carries exactly the note, on its own: a reader announces the
    // whole of it instead of a long card name cut short.
    final node = tester.getSemantics(find.byKey(const Key('noteLine')));
    expect(node.label, 'Your note: $note');
    expect(find.bySemanticsLabel('Your note: $note'), findsOneWidget);
    // And it is not the same node as the visit's date and time.
    expect(
      find.bySemanticsLabel(RegExp('^Your note'), skipOffstage: false),
      findsOneWidget,
    );
    semantics.dispose();
  });
}

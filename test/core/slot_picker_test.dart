import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/doctor/domain/doctor_slots.dart';
import 'package:moonlight/shared/widgets/slot_picker.dart';

Slot _slot(String id, String utc, String local) => Slot(
  id: id,
  startsAt: DateTime.parse(utc),
  endsAt: DateTime.parse(utc).add(const Duration(minutes: 30)),
  local: local,
);

void main() {
  final slots = DoctorSlots(
    doctorId: 'doc-1',
    timezone: 'Africa/Cairo',
    days: [
      SlotDay(
        date: '2026-11-02',
        slots: [
          _slot('a', '2026-11-02T07:00:00Z', '09:00'),
          _slot('b', '2026-11-02T07:30:00Z', '09:30'),
        ],
      ),
      SlotDay(
        date: '2026-11-03',
        slots: [_slot('c', '2026-11-03T14:00:00Z', '16:00')],
      ),
      const SlotDay(date: '2026-11-04', slots: []),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    String lang,
    ValueChanged<Slot> onTap, [
    Slot? selected,
    DoctorSlots? data,
    String? initialDate,
  ]) {
    return tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SlotPicker(
            slots: data ?? slots,
            selected: selected,
            onSelected: onTap,
            initialDate: initialDate,
          ),
        ),
      ),
    );
  }

  String clock(String lang, int h, int m) =>
      DateFormat.jm(lang).format(DateTime(2000, 1, 1, h, m));

  testWidgets('selected slot uses primary fill and contrasting text', (
    tester,
  ) async {
    await pump(tester, 'ar', (_) {}, slots.days.first.slots.first);
    await tester.pumpAndSettle();
    final chip = tester.widget<ChoiceChip>(find.byKey(const Key('slot-a')));
    final context = tester.element(find.byKey(const Key('slot-a')));
    final scheme = Theme.of(context).colorScheme;
    expect(chip.selected, isTrue);
    expect(chip.selectedColor, scheme.primary);
    expect(chip.labelStyle?.color, scheme.onPrimary);
  });

  testWidgets('shows the API clinic-local times, whatever the device zone', (
    tester,
  ) async {
    await pump(tester, 'en', (_) {});
    await tester.pumpAndSettle();

    // 07:00Z is shown as the slot's `local` 09:00, never converted.
    expect(find.text(clock('en', 9, 0)), findsOneWidget);
    expect(find.text(clock('en', 9, 30)), findsOneWidget);
    expect(find.text(clock('en', 7, 0)), findsNothing);
  });

  testWidgets('groups slots by day and hides days without slots', (
    tester,
  ) async {
    Slot? tapped;
    await pump(tester, 'en', (s) => tapped = s);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('day-2026-11-02')), findsOneWidget);
    expect(find.byKey(const Key('day-2026-11-03')), findsOneWidget);
    expect(find.byKey(const Key('day-2026-11-04')), findsNothing);
    expect(find.byKey(const Key('slot-c')), findsNothing);

    await tester.tap(find.byKey(const Key('day-2026-11-03')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('slot-a')), findsNothing);
    await tester.tap(find.byKey(const Key('slot-c')));

    expect(tapped?.id, 'c');
  });

  testWidgets('a day in the window with no open time says so', (tester) async {
    final windowed = DoctorSlots(
      doctorId: 'doc-1',
      timezone: 'Africa/Cairo',
      days: [
        SlotDay(
          date: '2026-11-02',
          slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
        ),
      ],
      windowStart: DateTime(2026, 11, 2),
      windowEnd: DateTime(2026, 11, 4),
    );
    await pump(tester, 'en', (_) {}, null, windowed);
    await tester.pumpAndSettle();

    // The API only returns days with an open slot; the days it left out are still in the strip.
    expect(find.byKey(const Key('day-2026-11-03')), findsOneWidget);
    expect(find.byKey(const Key('day-2026-11-04')), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-11-04')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-times-2026-11-04')), findsOneWidget);
    expect(find.text('No available appointments'), findsOneWidget);
  });

  testWidgets('a holiday day names the holiday instead of hiding', (
    tester,
  ) async {
    final withHoliday = DoctorSlots(
      doctorId: 'doc-1',
      timezone: 'Africa/Cairo',
      days: [
        SlotDay(
          date: '2026-11-02',
          slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
        ),
      ],
      closedDates: const [ClosedDate(date: '2026-11-03', name: 'Eid')],
      windowStart: DateTime(2026, 11, 2),
      windowEnd: DateTime(2026, 11, 3),
    );
    await pump(tester, 'en', (_) {}, null, withHoliday);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('day-2026-11-03')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('closed-2026-11-03')), findsOneWidget);
    expect(find.text('The clinic is closed: Eid'), findsOneWidget);
    expect(find.text('No available appointments'), findsOneWidget);
  });

  testWidgets('a day the doctor is away on is labelled as his own leave', (
    tester,
  ) async {
    // doctorLeave: the doctor is away, so his whole day is closed even though the clinic is open. The patient reads the
    // leave, never the clinic's own reason for it.
    final onLeave = DoctorSlots(
      doctorId: 'doc-1',
      timezone: 'Africa/Cairo',
      days: [
        SlotDay(
          date: '2026-11-02',
          slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
        ),
      ],
      closedDays: const [
        ClosedDay(
          date: '2026-11-06',
          reason: ClosedDayReason.doctorLeave,
        ),
      ],
      windowStart: DateTime(2026, 11, 2),
      windowEnd: DateTime(2026, 11, 8),
    );
    await pump(tester, 'en', (_) {}, null, onLeave);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('day-2026-11-06')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('closed-2026-11-06')), findsOneWidget);
    expect(find.text('The doctor is away on this day'), findsOneWidget);
    expect(find.text('No available appointments'), findsOneWidget);
  });

  testWidgets('a weekly closure is labelled as one, not as an empty day', (
    tester,
  ) async {
    final withReasons = DoctorSlots(
      doctorId: 'doc-1',
      timezone: 'Africa/Cairo',
      days: [
        SlotDay(
          date: '2026-11-02',
          slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
        ),
      ],
      closedDays: const [
        ClosedDay(date: '2026-11-06', reason: ClosedDayReason.weeklyClosed),
        ClosedDay(date: '2026-11-07', reason: ClosedDayReason.full),
        ClosedDay(date: '2026-11-08', reason: ClosedDayReason.notPublished),
      ],
      windowStart: DateTime(2026, 11, 2),
      windowEnd: DateTime(2026, 11, 8),
    );
    await pump(tester, 'en', (_) {}, null, withReasons);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('day-2026-11-06')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('closed-2026-11-06')), findsOneWidget);
    expect(find.text('Closed every week'), findsOneWidget);
    // The reason, then the same line the website shows: there is nothing to book.
    expect(find.text('No available appointments'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-11-07')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('full-2026-11-07')), findsOneWidget);
    expect(find.text('This day is fully booked'), findsOneWidget);
    expect(find.text('No available appointments'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-11-08')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-times-2026-11-08')), findsOneWidget);
    expect(find.text('No available appointments'), findsOneWidget);
  });

  testWidgets(
    'a holiday with no name in closedDays takes it from closedDates',
    (tester) async {
      // The holiday list still carries the name when the reason entry does not, and the pane must not show a label with
      // nothing after the colon.
      final unnamed = DoctorSlots(
        doctorId: 'doc-1',
        timezone: 'Africa/Cairo',
        days: [
          SlotDay(
            date: '2026-11-02',
            slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
          ),
        ],
        closedDates: const [ClosedDate(date: '2026-11-03', name: 'Eid')],
        closedDays: const [
          ClosedDay(date: '2026-11-03', reason: ClosedDayReason.holiday),
          ClosedDay(date: '2026-11-04', reason: ClosedDayReason.holiday),
        ],
        windowStart: DateTime(2026, 11, 2),
        windowEnd: DateTime(2026, 11, 4),
      );
      await pump(tester, 'en', (_) {}, null, unnamed);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('day-2026-11-03')));
      await tester.pumpAndSettle();
      expect(find.text('The clinic is closed: Eid'), findsOneWidget);

      // Named nowhere: the pane says there is nothing to book instead of a label with an empty name.
      await tester.tap(find.byKey(const Key('day-2026-11-04')));
      await tester.pumpAndSettle();
      expect(find.text('The clinic is closed: '), findsNothing);
      expect(find.text('No available appointments'), findsWidgets);
    },
  );

  testWidgets('says the same Arabic sentence the website says', (tester) async {
    // One story on both clients: the reason, then «لا توجد مواعيد متاحة» in the same words.
    final arabic = DoctorSlots(
      doctorId: 'doc-1',
      timezone: 'Africa/Cairo',
      days: [
        SlotDay(
          date: '2026-11-02',
          slots: [_slot('a', '2026-11-02T07:00:00Z', '09:00')],
        ),
      ],
      closedDays: const [
        ClosedDay(date: '2026-11-06', reason: ClosedDayReason.weeklyClosed),
        ClosedDay(date: '2026-11-07', reason: ClosedDayReason.full),
        ClosedDay(
          date: '2026-11-09',
          reason: ClosedDayReason.holiday,
          name: 'عيد الفطر',
        ),
      ],
      windowStart: DateTime(2026, 11, 2),
      windowEnd: DateTime(2026, 11, 9),
    );
    await pump(tester, 'ar', (_) {}, null, arabic);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('day-2026-11-06')));
    await tester.pumpAndSettle();
    expect(find.text('العيادة مغلقة أسبوعيا'), findsOneWidget);
    expect(find.text('لا توجد مواعيد متاحة'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-11-07')));
    await tester.pumpAndSettle();
    expect(find.text('هذا اليوم مكتمل'), findsOneWidget);
    expect(find.text('لا توجد مواعيد متاحة'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-2026-11-09')));
    await tester.pumpAndSettle();
    expect(find.text('العيادة مغلقة: عيد الفطر'), findsOneWidget);
    expect(find.text('لا توجد مواعيد متاحة'), findsOneWidget);
  });

  testWidgets('renders in Arabic with right-to-left day strip', (tester) async {
    await pump(tester, 'ar', (_) {});
    await tester.pumpAndSettle();

    expect(find.text(clock('ar', 9, 0)), findsOneWidget);
    final first = tester.getCenter(find.byKey(const Key('day-2026-11-02')));
    final second = tester.getCenter(find.byKey(const Key('day-2026-11-03')));
    expect(first.dx, greaterThan(second.dx)); // earlier day starts on the right
  });

  testWidgets('opens on the day it is asked for, not the first open day', (
    tester,
  ) async {
    // A waiting-list entry names the day it is waiting for, and that is the day
    // the patient tapped Book on.
    await pump(tester, 'en', (_) {}, null, null, '2026-11-03');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('slot-c')), findsOneWidget);
    expect(find.byKey(const Key('slot-a')), findsNothing);
  });
  testWidgets('the day strip survives a 2x system text size at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136); // 320x568
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, 'ar', (_) {});
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'the day tiles must hold a 2x weekday and day number',
    );
  });
}

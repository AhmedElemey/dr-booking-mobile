import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/doctor/domain/doctor_slots.dart';
import 'package:moonlight/shared/widgets/slot_picker.dart';

/// The time chips under the day strip are pills sized by a grid delegate. They
/// used to be pinned to 46dp whatever the system text size was, so on a 320dp
/// phone at 1.6x the clock label grew past the pill and its descenders were cut.
Slot _slot(String id, String utc, String local) => Slot(
  id: id,
  startsAt: DateTime.parse(utc),
  endsAt: DateTime.parse(utc).add(const Duration(minutes: 30)),
  local: local,
);

final _slots = DoctorSlots(
  doctorId: 'doc-1',
  timezone: 'Africa/Cairo',
  days: [
    SlotDay(
      date: '2026-11-02',
      slots: [
        _slot('a', '2026-11-02T07:00:00Z', '09:00'),
        _slot('b', '2026-11-02T07:30:00Z', '09:30'),
        _slot('c', '2026-11-02T08:00:00Z', '10:00'),
        _slot('d', '2026-11-02T10:30:00Z', '12:30'),
      ],
    ),
  ],
);

/// The phone this defect was found on: 320dp wide, Arabic, larger system text.
Future<void> _pumpAt(WidgetTester tester, {required double scale}) async {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: SlotPicker(slots: _slots, selected: null, onSelected: (_) {}),
      ),
    ),
  );
  // pumpWidget sets its own surface size; this test needs a 320dp phone.
  tester.view.physicalSize = const Size(640, 1136);
  tester.view.devicePixelRatio = 2;
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a time chip grows with the system text size at 320dp', (
    tester,
  ) async {
    await _pumpAt(tester, scale: 1.0);
    final base = tester.getSize(find.byKey(const Key('slot-a')));
    final baseLabel = tester.getSize(
      find
          .descendant(
            of: find.byKey(const Key('slot-a')),
            matching: find.byType(Text),
          )
          .first,
    );

    await _pumpAt(tester, scale: 1.6);
    expect(tester.takeException(), isNull);
    final grown = tester.getSize(find.byKey(const Key('slot-a')));
    final grownLabel = tester.getSize(
      find
          .descendant(
            of: find.byKey(const Key('slot-a')),
            matching: find.byType(Text),
          )
          .first,
    );

    expect(
      grown.height,
      greaterThan(base.height),
      reason:
          'at 1.6x the chip has to be taller than at 1.0x; a fixed height '
          'clips the clock label',
    );
    expect(
      grown.width,
      greaterThanOrEqualTo(base.width),
      reason: 'the pill has to stay wide enough for the wider label',
    );
    expect(
      grown.height,
      greaterThanOrEqualTo(grownLabel.height + 8),
      reason: 'the clock label has to fit inside the pill with its padding',
    );
    expect(
      grownLabel.height,
      greaterThan(baseLabel.height),
      reason:
          'the label really is drawn larger at 1.6x, so the chip has to '
          'follow it',
    );
  });
}

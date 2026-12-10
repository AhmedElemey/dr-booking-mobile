import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/waiting_list/presentation/join_waiting_list.dart';

/// The waiting-list calendar only offers days with no open times. When a
/// doctor has open times every day that set is empty, and the button used to
/// open a calendar where every day was greyed out and OK did nothing.
void main() {
  test('a fully open window leaves nothing to wait for', () {
    final open = {
      '2026-12-12',
      '2026-12-13',
      '2026-12-14',
      '2026-12-15',
      '2026-12-16',
      '2026-12-17',
    };
    final days = selectableWaitingDays(
      first: DateTime(2026, 12, 12),
      last: DateTime(2026, 12, 17),
      open: open,
      closed: const {},
    );
    expect(days, isEmpty);
  });

  test('a day with no open times is offered', () {
    final days = selectableWaitingDays(
      first: DateTime(2026, 12, 12),
      last: DateTime(2026, 12, 18),
      open: {'2026-12-12', '2026-12-13'},
      closed: const {},
    );
    expect(days.map((d) => '${d.year}-${d.month}-${d.day}'), [
      '2026-12-14',
      '2026-12-15',
      '2026-12-16',
      '2026-12-17',
      '2026-12-18',
    ]);
  });

  test('a closed day is not offered either', () {
    final days = selectableWaitingDays(
      first: DateTime(2026, 12, 12),
      last: DateTime(2026, 12, 14),
      open: {'2026-12-12'},
      closed: {'2026-12-13'},
    );
    expect(days.map((d) => d.day), [14]);
  });
}

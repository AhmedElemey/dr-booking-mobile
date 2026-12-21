import 'package:flutter/material.dart';

import '../../core/format/clinic_time.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../features/doctor/domain/doctor_slots.dart';

/// One day in the strip: open slots, a holiday the clinic is closed for, or a day inside the window the API was asked
/// for that came back with no open time left.
class _PickerDay {
  const _PickerDay(
    this.date,
    this.slots,
    this.closedName, {
    this.reason,
    this.noOpenTimes = false,
  });

  final String date;
  final List<Slot> slots;

  /// The holiday's name when the clinic is closed that day, from the API's `closedDates`.
  final String? closedName;

  /// Why the clinic gave for the day having no open slot, from the API's `closedDays`.
  final ClosedDayReason? reason;

  /// The day is inside the requested window and the API returned no open slot in it.
  final bool noOpenTimes;

  bool get isClosed =>
      closedName != null ||
      reason == ClosedDayReason.weeklyClosed ||
      reason == ClosedDayReason.doctorLeave;
  bool get hasSlots => slots.isNotEmpty;
  bool get isUnavailable => isClosed || noOpenTimes;
}

/// A date strip plus a grid of the selected day's open slots. Everything is
/// shown in clinic time, taken from the API's `date` and `local` fields.
class SlotPicker extends StatefulWidget {
  const SlotPicker({
    super.key,
    required this.slots,
    required this.selected,
    required this.onSelected,
    this.initialDate,
  });

  final DoctorSlots slots;
  final Slot? selected;
  final ValueChanged<Slot> onSelected;

  /// The day to open on when nothing is selected yet, as the API's `date`
  /// (`yyyy-MM-dd`). A waiting-list entry names the day the patient is waiting
  /// for, and that is the day they asked to book.
  final String? initialDate;

  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> {
  late List<_PickerDay> _days;
  late int _dayIndex;

  @override
  void initState() {
    super.initState();
    _days = _allDays();
    _dayIndex = _indexOfSelected();
  }

  @override
  void didUpdateWidget(SlotPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slots != widget.slots) {
      _days = _allDays();
      _dayIndex = _dayIndex.clamp(0, _days.length - 1);
    }
  }

  /// Every day of the window the API was asked for: the days with open slots, the holidays it named, and the days it
  /// left out, which have no open time. An unavailable day stays in the strip with its reason, so a gap is never
  /// mistaken for missing data. Days outside a known window are dropped, as before.
  List<_PickerDay> _allDays() {
    final byDate = <String, _PickerDay>{
      for (final day in widget.slots.days)
        if (day.slots.isNotEmpty)
          day.date: _PickerDay(day.date, day.slots, null),
      for (final closed in widget.slots.closedDates)
        closed.date: _PickerDay(closed.date, const [], closed.name),
      // The API's own reason wins over the holiday list: it covers a weekly closure and a full day too, and a day it
      // calls not published stays quiet rather than claiming a closure.
      for (final closed in widget.slots.closedDays)
        closed.date: _PickerDay(
          closed.date,
          const [],
          // A holiday whose closedDays entry carries no name takes the name from the holiday list, so the pane never
          // says «العيادة مغلقة:» with nothing after it.
          closed.reason == ClosedDayReason.holiday
              ? (closed.name ?? widget.slots.closedOn(closed.date)?.name)
              : null,
          reason: closed.reason,
          noOpenTimes: true,
        ),
    };
    final start = widget.slots.windowStart;
    final end = widget.slots.windowEnd;
    if (start != null && end != null) {
      for (
        var day = DateTime(start.year, start.month, start.day);
        !day.isAfter(end);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final date = ClinicTime.apiDate(day);
        byDate.putIfAbsent(
          date,
          () => _PickerDay(date, const [], null, noOpenTimes: true),
        );
      }
    }
    return byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  int _indexOfSelected() {
    final selected = widget.selected;
    // Without a choice, start on the day the caller asked for, else the first
    // day that has times.
    final firstOpen = _days.indexWhere((d) => d.hasSlots);
    if (selected == null) {
      final fallback = firstOpen < 0 ? 0 : firstOpen;
      final wanted = widget.initialDate;
      if (wanted == null) return fallback;
      final index = _days.indexWhere((d) => d.date == wanted);
      return index < 0 ? fallback : index;
    }
    final index = _days.indexWhere(
      (d) => d.slots.any((s) => s.id == selected.id),
    );
    return index < 0 ? (firstOpen < 0 ? 0 : firstOpen) : index;
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final day = _days[_dayIndex];
    final date = ClinicTime.parseDate(day.date);
    // How far the system text size sits above the default, capped at the app's
    // 1.6x ceiling. Everything that wraps a text label grows by this, so a
    // larger setting makes the boxes bigger instead of clipping the words.
    final textGrowth = (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
      0.0,
      1.0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          // The day tile is a weekday label over the day number. A larger
          // system text size makes both taller and the weekday wider, so the
          // strip grows with the text instead of clipping the tile.
          height: 82 + textGrowth * 44,
          child: ListView.separated(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _days.length,
            separatorBuilder: (context, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final d = ClinicTime.parseDate(_days[index].date);
              final selected = index == _dayIndex;
              final scheme = theme.colorScheme;
              final closed = _days[index].isClosed;
              final unavailable = _days[index].isUnavailable;
              return Material(
                color: selected
                    ? scheme.primary
                    : unavailable
                    ? scheme.surfaceContainerHighest
                    : scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: selected ? scheme.primary : scheme.outlineVariant,
                  ),
                ),
                child: InkWell(
                  key: Key('day-${_days[index].date}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _dayIndex = index),
                  child: SizedBox(
                    width: 64 + textGrowth * 44,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          ClinicTime.weekday(d, locale),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ClinicTime.dayNumber(d, locale),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: selected
                                ? scheme.onPrimary
                                : unavailable
                                ? scheme.outline
                                : null,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (unavailable)
                          Icon(
                            closed
                                ? Icons.event_busy_outlined
                                : Icons.schedule_outlined,
                            size: 14,
                            color: selected ? scheme.onPrimary : scheme.outline,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
          child: Text(
            ClinicTime.date(date, locale),
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (day.isUnavailable)
          Expanded(
            child: Center(
              key: Key(
                day.isClosed
                    ? 'closed-${day.date}'
                    : day.reason == ClosedDayReason.full
                    ? 'full-${day.date}'
                    : 'no-times-${day.date}',
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      day.isClosed || day.reason == ClosedDayReason.full
                          ? Icons.event_busy_outlined
                          : Icons.schedule_outlined,
                      size: 44,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      switch (day.reason) {
                        ClosedDayReason.holiday =>
                          (day.closedName ?? '').isEmpty
                              ? l10n.dayNoOpenTimes
                              : l10n.closedHoliday(day.closedName!),
                        ClosedDayReason.weeklyClosed => l10n.dayClosedWeekly,
                        ClosedDayReason.doctorLeave => l10n.dayDoctorLeave,
                        ClosedDayReason.full => l10n.dayFull,
                        // No reason from the API: an older response names holidays only, and anything else is quiet.
                        _ =>
                          day.closedName != null
                              ? l10n.closedHoliday(day.closedName!)
                              : l10n.dayNoOpenTimes,
                      },
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    // A closed or full day says why and then, in the same words the website uses, that there is
                    // nothing to book. An unpublished day already says only that, so it does not repeat it.
                    if (day.closedName != null ||
                        day.reason == ClosedDayReason.holiday ||
                        day.reason == ClosedDayReason.weeklyClosed ||
                        day.reason == ClosedDayReason.doctorLeave ||
                        day.reason == ClosedDayReason.full)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 6),
                        child: Text(
                          l10n.dayNoOpenTimes,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          )
        else
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16),
              // The time chip is a pill around the clock label. A larger
              // system text size makes that label taller and wider, so the tile
              // grows with it: a fixed 46dp tile left the label spilling out of
              // the pill on a 320dp phone at 1.6x, and a fixed 110dp column was
              // too narrow for the same label.
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 110 + textGrowth * 40,
                mainAxisExtent: 46 + textGrowth * 30,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: day.slots.length,
              itemBuilder: (context, index) {
                final slot = day.slots[index];
                final scheme = Theme.of(context).colorScheme;
                final label = ClinicTime.time(
                  ClinicTime.parseTime(slot.local),
                  locale,
                );
                return ChoiceChip(
                  key: Key('slot-${slot.id}'),
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                  selected: widget.selected?.id == slot.id,
                  selectedColor: scheme.primary,
                  labelStyle: TextStyle(
                    color: widget.selected?.id == slot.id
                        ? scheme.onPrimary
                        : scheme.onSurface,
                  ),
                  showCheckmark: false,
                  onSelected: (_) => widget.onSelected(slot),
                );
              },
            ),
          ),
      ],
    );
  }
}

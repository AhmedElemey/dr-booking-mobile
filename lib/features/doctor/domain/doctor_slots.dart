/// One bookable time. `local` is the clinic-local wall-clock time (`HH:mm`).
class Slot {
  const Slot({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    required this.local,
  });

  final String id;
  final DateTime startsAt;
  final DateTime endsAt;
  final String local;

  factory Slot.fromJson(Map<String, dynamic> json) => Slot(
    id: json['id'] as String,
    startsAt: DateTime.parse(json['startsAt'] as String).toUtc(),
    endsAt: DateTime.parse(json['endsAt'] as String).toUtc(),
    local: json['local'] as String,
  );
}

class SlotDay {
  const SlotDay({required this.date, required this.slots});

  /// Clinic-local calendar date, `yyyy-MM-dd`.
  final String date;
  final List<Slot> slots;

  factory SlotDay.fromJson(Map<String, dynamic> json) => SlotDay(
    date: json['date'] as String,
    slots: [
      for (final s in json['slots'] as List)
        Slot.fromJson(s as Map<String, dynamic>),
    ],
  );
}

/// A day the clinic is closed for a holiday (`closedDates`).
class ClosedDate {
  const ClosedDate({required this.date, required this.name});

  /// Clinic-local calendar date, `yyyy-MM-dd`.
  final String date;
  final String name;

  factory ClosedDate.fromJson(Map<String, dynamic> json) => ClosedDate(
    date: (json['date'] as String).substring(0, 10),
    name: (json['name'] as String?) ?? '',
  );
}

/// Why a day in the asked window has no open slot, from the API's `closedDays`.
enum ClosedDayReason {
  holiday,
  weeklyClosed,
  doctorLeave,
  full,
  notPublished,
  unknown,
}

/// A day with no open slot and the reason the clinic gave for it.
class ClosedDay {
  const ClosedDay({required this.date, required this.reason, this.name});

  /// Clinic-local calendar date, `yyyy-MM-dd`.
  final String date;
  final ClosedDayReason reason;

  /// The holiday's name, when the reason is a holiday.
  final String? name;

  factory ClosedDay.fromJson(Map<String, dynamic> json) => ClosedDay(
    date: (json['date'] as String).substring(0, 10),
    reason: switch (json['reason']) {
      'Holiday' => ClosedDayReason.holiday,
      'WeeklyClosed' => ClosedDayReason.weeklyClosed,
      // doctorLeave: the doctor himself is away, so his calendar is closed even when the clinic is open.
      'DoctorLeave' => ClosedDayReason.doctorLeave,
      'Full' => ClosedDayReason.full,
      'NotPublished' => ClosedDayReason.notPublished,
      _ => ClosedDayReason.unknown,
    },
    name: json['name'] as String?,
  );
}

/// `GET /doctors/{idOrSlug}/slots`: open slots grouped by clinic-local day.
class DoctorSlots {
  const DoctorSlots({
    required this.doctorId,
    required this.timezone,
    required this.days,
    this.closedDates = const [],
    this.closedDays = const [],
    this.windowStart,
    this.windowEnd,
  });

  final String doctorId;
  final String timezone;
  final List<SlotDay> days;

  /// Holidays in the window (empty unless the clinic uses the holiday calendar).
  final List<ClosedDate> closedDates;

  /// Every date in the window with no open slot, and why: a holiday, a weekday the clinic does not work, a day whose
  /// slots are all taken, or a schedule that is not published yet. Empty against an older API.
  final List<ClosedDay> closedDays;

  /// First and last clinic-local date the request asked for, when the caller knows them. The API only returns the
  /// days that have an open slot, so the picker needs these to show the days in between with their own reason instead
  /// of dropping them silently.
  final DateTime? windowStart;
  final DateTime? windowEnd;

  /// The clinic's calendar date at [nowUtc] (date only, zone-less). The API
  /// sends no zone offset, so it is worked out from the first slot, whose UTC
  /// instant and clinic wall-clock time are both known. Null without slots.
  DateTime? clinicToday(DateTime nowUtc) {
    for (final day in days) {
      for (final slot in day.slots) {
        final parts = day.date.substring(0, 10).split('-').map(int.parse);
        final [y, m, d] = parts.toList();
        final hm = slot.local.split(':').map(int.parse).toList();
        final wall = DateTime.utc(y, m, d, hm[0], hm[1]);
        final offset = wall.difference(slot.startsAt.toUtc());
        final local = nowUtc.toUtc().add(offset);
        return DateTime(local.year, local.month, local.day);
      }
    }
    return null;
  }

  bool get isEmpty => days.every((d) => d.slots.isEmpty);

  factory DoctorSlots.fromJson(
    Map<String, dynamic> json, {
    DateTime? windowStart,
    DateTime? windowEnd,
  }) => DoctorSlots(
    doctorId: json['doctorId'] as String,
    timezone: json['timezone'] as String,
    days: [
      for (final d in json['days'] as List)
        SlotDay.fromJson(d as Map<String, dynamic>),
    ],
    closedDates: [
      if (json['closedDates'] is List)
        for (final c in json['closedDates'] as List)
          ClosedDate.fromJson(c as Map<String, dynamic>),
    ],
    closedDays: [
      if (json['closedDays'] is List)
        for (final c in json['closedDays'] as List)
          ClosedDay.fromJson(c as Map<String, dynamic>),
    ],
  );

  /// The reason the clinic gave for [date] (`yyyy-MM-dd`) having no open slot, if it gave one.
  ClosedDay? closedDayOn(String date) {
    for (final c in closedDays) {
      if (c.date == date) return c;
    }
    return null;
  }

  /// The holiday on [date] (`yyyy-MM-dd`), if the clinic is closed that day.
  ClosedDate? closedOn(String date) {
    for (final c in closedDates) {
      if (c.date == date) return c;
    }
    return null;
  }
}

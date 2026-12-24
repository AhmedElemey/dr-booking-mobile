import '../../../shared/domain/clinic.dart';
import '../../doctor/domain/doctor.dart';
import '../../doctor/domain/doctor_slots.dart';

/// What the patient has picked so far, kept across the login detour so a guest
/// who signs in lands back on the same confirm screen.
class BookingDraft {
  const BookingDraft({
    required this.doctor,
    required this.slot,
    required this.timezone,
    required this.slotDate,
    this.service,
    this.note = '',
    this.referralSource,
  });

  final Doctor doctor;
  final Slot slot;
  final String timezone;

  /// Clinic-local `yyyy-MM-dd` of the slot.
  final String slotDate;

  /// The visit type picked on the confirm step. It lives here and not in the
  /// screen's state because a guest who signs in on that step comes back to a
  /// screen built from scratch.
  final ServiceItem? service;

  /// What the patient typed in the note field, kept for the same reason.
  final String note;

  /// «عرفتنا منين» (F10): the code of the answer picked on the confirm step.
  final String? referralSource;

  /// The same booking, with the confirm step's answers replaced.
  BookingDraft withConfirmStep({
    required ServiceItem? service,
    required String note,
    required String? referralSource,
  }) => BookingDraft(
    doctor: doctor,
    slot: slot,
    timezone: timezone,
    slotDate: slotDate,
    service: service,
    note: note,
    referralSource: referralSource,
  );
}

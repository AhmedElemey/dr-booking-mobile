import '../../appointments/domain/appointment.dart';
import '../../doctor/domain/doctor.dart';
import '../../doctor/domain/doctor_slots.dart';
import '../../family/domain/family_member.dart';
import '../../insurance/domain/insurance.dart';

/// What the patient has picked so far, kept across the login detour so a guest
/// who signs in lands back on the same confirm screen.
class BookingDraft {
  const BookingDraft({
    required this.doctor,
    required this.slot,
    required this.timezone,
    required this.slotDate,
    this.mode = AppointmentMode.inPerson,
    this.useInsurance = false,
    this.insurer,
    this.insuranceMemberNumber = '',
    this.familyMember,
  });

  final Doctor doctor;
  final Slot slot;
  final String timezone;

  /// Clinic-local `yyyy-MM-dd` of the slot.
  final String slotDate;

  /// Video or in person, picked on the confirm step. The visit details live
  /// here and not in the screen's state because a guest who signs in on that
  /// step comes back to a screen built from scratch.
  final AppointmentMode mode;

  /// Whether the patient turned the insurance card on there.
  final bool useInsurance;

  /// The insurer he picked, when the card is on.
  final InsuranceProvider? insurer;

  /// What he typed in the member-number field.
  final String insuranceMemberNumber;

  /// The family member the booking is for, or null when it is for himself.
  final FamilyMember? familyMember;

  /// The same booking, with the visit details replaced.
  BookingDraft withVisitDetails({
    required AppointmentMode mode,
    required bool useInsurance,
    required InsuranceProvider? insurer,
    required String insuranceMemberNumber,
    required FamilyMember? familyMember,
  }) => BookingDraft(
    doctor: doctor,
    slot: slot,
    timezone: timezone,
    slotDate: slotDate,
    mode: mode,
    useInsurance: useInsurance,
    insurer: insurer,
    insuranceMemberNumber: insuranceMemberNumber,
    familyMember: familyMember,
  );
}

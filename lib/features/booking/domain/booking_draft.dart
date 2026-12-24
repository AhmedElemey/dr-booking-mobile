import '../../../shared/domain/clinic.dart';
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
    this.service,
    this.note = '',
    this.referralSource,
    this.couponCode = '',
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

  /// The visit type picked on the confirm step. The answers of that step live
  /// here and not in the screen's state because a guest who signs in on it
  /// comes back to a screen built from scratch.
  final ServiceItem? service;

  /// What the patient typed in the note field, kept for the same reason.
  final String note;

  /// «عرفتنا منين» (F10): the code of the answer picked on the confirm step.
  final String? referralSource;

  /// The coupon code the patient typed on the confirm step, whether or not it
  /// was checked. Kept so the sign-in detour does not empty the field; it is
  /// not applied by itself, the patient still presses apply.
  final String couponCode;

  /// Video or in person, picked on the confirm step.
  final AppointmentMode mode;

  /// Whether the patient turned the insurance card on there.
  final bool useInsurance;

  /// The insurer he picked, when the card is on.
  final InsuranceProvider? insurer;

  /// What he typed in the member-number field.
  final String insuranceMemberNumber;

  /// The family member the booking is for, or null when it is for himself.
  final FamilyMember? familyMember;

  /// The same booking, with the step's own answers replaced. The visit details
  /// are carried over untouched, so this call never wipes what
  /// [withVisitDetails] kept.
  BookingDraft withConfirmStep({
    required ServiceItem? service,
    required String note,
    required String? referralSource,
    required String couponCode,
  }) => BookingDraft(
    doctor: doctor,
    slot: slot,
    timezone: timezone,
    slotDate: slotDate,
    service: service,
    note: note,
    referralSource: referralSource,
    couponCode: couponCode,
    mode: mode,
    useInsurance: useInsurance,
    insurer: insurer,
    insuranceMemberNumber: insuranceMemberNumber,
    familyMember: familyMember,
  );

  /// The same booking, with the visit details replaced. The step's own answers
  /// are carried over untouched, so this call never wipes what
  /// [withConfirmStep] kept.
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
    service: service,
    note: note,
    referralSource: referralSource,
    couponCode: couponCode,
    mode: mode,
    useInsurance: useInsurance,
    insurer: insurer,
    insuranceMemberNumber: insuranceMemberNumber,
    familyMember: familyMember,
  );
}

/// What the «سجّل عيادتك» form sends to `POST /clinic-signups` (CS1).
///
/// The form asks for one name in the language the doctor is reading, and the
/// same text fills the Arabic and the English field: the platform admin reads
/// the request and can correct both before the clinic is created.
class ClinicSignupRequest {
  const ClinicSignupRequest({
    required this.doctorName,
    required this.phone,
    required this.specialtyId,
    required this.clinicName,
    required this.governorateId,
    required this.cityId,
    required this.syndicateNumber,
    this.note,
  });

  final String doctorName;

  /// E.164, as `PhoneNumber.normalize` returns it.
  final String phone;
  final String specialtyId;
  final String clinicName;
  final String governorateId;
  final String cityId;

  /// The syndicate registration number, digits only. No card photo: the badge
  /// flow (`doctorVerification`) runs after the account exists.
  final String syndicateNumber;
  final String? note;

  Map<String, dynamic> toJson() {
    final trimmedNote = note?.trim();
    return {
      'doctorNameAr': doctorName,
      'doctorNameEn': doctorName,
      'phone': phone,
      'specialtyId': specialtyId,
      'clinicNameAr': clinicName,
      'clinicNameEn': clinicName,
      'governorateId': governorateId,
      'cityId': cityId,
      'syndicateNumber': syndicateNumber,
      if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
    };
  }
}

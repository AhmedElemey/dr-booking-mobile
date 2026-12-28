import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/features/clinic_signup/domain/clinic_signup_request.dart';

/// The body is the contract CS1's public endpoint takes; a key renamed here
/// would be a request the platform cannot read.
void main() {
  const request = ClinicSignupRequest(
    doctorName: 'Dr. Test',
    phone: '+201012345678',
    specialtyId: 'sp-general',
    clinicName: 'Test clinic',
    governorateId: 'g-cairo',
    cityId: 'c-nasr-city',
    syndicateNumber: '12345',
  );

  test('sends every field the endpoint requires', () {
    expect(request.toJson(), {
      'doctorNameAr': 'Dr. Test',
      'doctorNameEn': 'Dr. Test',
      'phone': '+201012345678',
      'specialtyId': 'sp-general',
      'clinicNameAr': 'Test clinic',
      'clinicNameEn': 'Test clinic',
      'governorateId': 'g-cairo',
      'cityId': 'c-nasr-city',
      'syndicateNumber': '12345',
    });
  });

  test('a note is optional and an empty one is not sent', () {
    expect(request.toJson().containsKey('note'), isFalse);

    const withNote = ClinicSignupRequest(
      doctorName: 'Dr. Test',
      phone: '+201012345678',
      specialtyId: 'sp-general',
      clinicName: 'Test clinic',
      governorateId: 'g-cairo',
      cityId: 'c-nasr-city',
      syndicateNumber: '12345',
      note: '  ',
    );
    expect(withNote.toJson().containsKey('note'), isFalse);
  });
}

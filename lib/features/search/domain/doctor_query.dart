/// Filters of a doctor search (`GET /doctors`).
class DoctorQuery {
  const DoctorQuery({
    this.specialtyId,
    this.city,
    this.region,
    this.clinic,
    this.text,
    this.insuranceProviderId,
    this.nearGovernorateId,
    this.nearCityId,
  });

  final String? specialtyId;
  final String? city;

  /// The governorate (`Cairo`, `Dakahlia`): the platform's regions.
  final String? region;

  /// Only doctors who work at this clinic (its slug).
  final String? clinic;

  /// Free-text doctor name.
  final String? text;

  /// Only doctors that accept this insurance provider (`insurance` feature).
  final String? insuranceProviderId;

  /// The patient's own place: their city, then their governorate, come first. It never hides a
  /// doctor, so the region and city filters keep letting them look elsewhere.
  final String? nearGovernorateId;
  final String? nearCityId;

  DoctorQuery copyWith({
    String? Function()? specialtyId,
    String? Function()? city,
    String? Function()? region,
    String? Function()? clinic,
    String? Function()? text,
    String? Function()? insuranceProviderId,
    String? Function()? nearGovernorateId,
    String? Function()? nearCityId,
  }) => DoctorQuery(
    specialtyId: specialtyId != null ? specialtyId() : this.specialtyId,
    city: city != null ? city() : this.city,
    region: region != null ? region() : this.region,
    clinic: clinic != null ? clinic() : this.clinic,
    text: text != null ? text() : this.text,
    insuranceProviderId: insuranceProviderId != null
        ? insuranceProviderId()
        : this.insuranceProviderId,
    nearGovernorateId: nearGovernorateId != null
        ? nearGovernorateId()
        : this.nearGovernorateId,
    nearCityId: nearCityId != null ? nearCityId() : this.nearCityId,
  );

  @override
  bool operator ==(Object other) =>
      other is DoctorQuery &&
      other.specialtyId == specialtyId &&
      other.city == city &&
      other.region == region &&
      other.clinic == clinic &&
      other.text == text &&
      other.insuranceProviderId == insuranceProviderId &&
      other.nearGovernorateId == nearGovernorateId &&
      other.nearCityId == nearCityId;

  @override
  int get hashCode =>
      Object.hash(
        specialtyId,
        city,
        region,
        clinic,
        text,
        insuranceProviderId,
        nearGovernorateId,
        nearCityId,
      );
}

/// A clinic's public page (`GET /clinics/{slug}`): the place the platform's
/// `/c/{slug}` short links lead to.
class ClinicPage {
  const ClinicPage({
    required this.id,
    required this.slug,
    required this.name,
    this.address,
    this.city,
    this.region,
    this.phone,
    this.timezone,
    this.logoUrl,
    this.coverImageUrl,
    this.doctors = 0,
    this.reportsEnabled = false,
  });

  final String id;
  final String slug;
  final String name;
  final String? address;
  final String? city;

  /// The governorate the clinic belongs to (`Cairo`, `Dakahlia`).
  final String? region;
  final String? phone;
  final String? timezone;
  final String? logoUrl;
  final String? coverImageUrl;

  /// How many doctors work at this clinic.
  final int doctors;

  /// Whether this clinic takes patient reports right now: the page offers the
  /// report link only when it does.
  final bool reportsEnabled;

  factory ClinicPage.fromJson(Map<String, dynamic> json) => ClinicPage(
    id: json['id'] as String,
    slug: json['slug'] as String,
    name: json['name'] as String,
    address: json['address'] as String?,
    city: json['city'] as String?,
    region: json['region'] as String?,
    phone: json['phone'] as String?,
    timezone: json['timezone'] as String?,
    logoUrl: json['logoUrl'] as String?,
    coverImageUrl: json['coverImageUrl'] as String?,
    doctors: (json['doctors'] as num?)?.toInt() ?? 0,
    reportsEnabled: json['reportsEnabled'] as bool? ?? false,
  );
}

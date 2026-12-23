/// One doctor the patient saved (backend F9.1, `GET /api/v1/me/favorites`).
///
/// A favourite is a doctor, not a doctor at a clinic: the same heart follows
/// him wherever he works, and the clinic fields are where he works today, shown
/// so the list can say where to book.
class FavoriteDoctor {
  const FavoriteDoctor({
    required this.doctorId,
    required this.name,
    required this.savedAt,
    this.slug,
    this.photoUrl,
    this.specialtyName,
    this.clinicSlug,
    this.clinicName,
    this.consultationFeeEgp,
  });

  factory FavoriteDoctor.fromJson(Map<String, dynamic> json) => FavoriteDoctor(
    doctorId: json['doctorId'] as String,
    name: json['name'] as String? ?? '',
    savedAt: DateTime.parse(json['savedAt'] as String),
    slug: json['slug'] as String?,
    photoUrl: json['photoUrl'] as String?,
    specialtyName: json['specialtyName'] as String?,
    clinicSlug: json['clinicSlug'] as String?,
    clinicName: json['clinicName'] as String?,
    // The fee follows the public catalog's own rule: present only while the
    // doctor shows his prices and the clinic publishes them.
    consultationFeeEgp: (json['consultationFeeEgp'] as num?)?.toDouble(),
  );

  final String doctorId;
  final String name;
  final DateTime savedAt;
  final String? slug;
  final String? photoUrl;
  final String? specialtyName;
  final String? clinicSlug;
  final String? clinicName;
  final double? consultationFeeEgp;
}

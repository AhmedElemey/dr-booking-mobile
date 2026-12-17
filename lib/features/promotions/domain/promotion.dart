enum DiscountType {
  percent,
  fixed;

  static DiscountType parse(String? value) =>
      value == 'Fixed' ? fixed : percent;
}

/// A public offer (`GET /promotions`).
class Promotion {
  const Promotion({
    required this.code,
    required this.title,
    required this.discountType,
    required this.value,
    this.description,
    this.validTo,
    this.doctorId,
    this.serviceId,
    this.clinicId,
    this.clinicName,
    this.clinicSlug,
    this.imageUrl,
    this.platformOffer = false,
    this.appliesToAllClinics = false,
    this.clinicCount = 0,
  });

  final String code;
  final String title;
  final String? description;
  final DiscountType discountType;
  final num value;

  /// Last day the code works, `yyyy-MM-dd`.
  final String? validTo;
  final String? doctorId;
  final String? serviceId;

  /// The clinic the code belongs to. A code works only there, so the card says
  /// so and takes the patient into that clinic. Null on older payloads.
  final String? clinicId;
  final String? clinicName;
  final String? clinicSlug;

  /// The offer's banner, set in the console for the home screen. Null keeps the
  /// plain card.
  final String? imageUrl;

  /// True when the card has a banner to draw across its top.
  bool get hasBanner => (imageUrl ?? '').trim().isNotEmpty;

  /// True when the platform runs the coupon rather than a clinic: the card
  /// names the platform and the clinics it reaches instead of one clinic, and
  /// tapping it opens the doctors search.
  final bool platformOffer;

  /// On a platform offer, whether the code works at every clinic.
  final bool appliesToAllClinics;

  /// On a platform offer, how many clinics it reaches when it is not every one.
  final int clinicCount;

  factory Promotion.fromJson(Map<String, dynamic> json) => Promotion(
    code: json['code'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    discountType: DiscountType.parse(json['discountType'] as String?),
    value: json['value'] as num,
    validTo: (json['validTo'] as String?)?.substring(0, 10),
    doctorId: json['doctorId'] as String?,
    serviceId: json['serviceId'] as String?,
    clinicId: json['clinicId'] as String?,
    clinicName: json['clinicName'] as String?,
    clinicSlug: json['clinicSlug'] as String?,
    imageUrl: json['imageUrl'] as String?,
    platformOffer: json['platformOffer'] == true,
    appliesToAllClinics: json['appliesToAllClinics'] == true,
    clinicCount: (json['clinicCount'] as num?)?.toInt() ?? 0,
  );
}

/// The reasons `POST /coupons/validate` gives for refusing a code.
enum CouponReason {
  notFound,
  expired,
  notStarted,
  exhausted,
  perPatientLimit,
  notApplicable,
  noPrice,
  unknown;

  static CouponReason parse(String? value) => switch (value) {
    'NotFound' => notFound,
    'Expired' => expired,
    'NotStarted' => notStarted,
    'Exhausted' => exhausted,
    'PerPatientLimit' => perPatientLimit,
    'NotApplicable' => notApplicable,
    'NoPrice' => noPrice,
    _ => unknown,
  };
}

/// `{valid, discountEgp, totalEgp, reason?}`
class CouponValidation {
  const CouponValidation({
    required this.code,
    required this.valid,
    this.discountEgp,
    this.totalEgp,
    this.reason,
    this.errorCode,
  });

  final String code;
  final bool valid;

  /// Null while the clinic hides prices: the code applies, its amount does not show.
  final num? discountEgp;
  final num? totalEgp;
  final CouponReason? reason;

  /// The refusal code the API names (`COUPON_INVALID`, `COUPON_EXPIRED`, ...),
  /// read from the response's `code` field. Null on a valid coupon.
  final String? errorCode;

  factory CouponValidation.fromJson(String code, Map<String, dynamic> json) {
    final valid = json['valid'] == true;
    return CouponValidation(
      code: code,
      valid: valid,
      discountEgp: json['discountEgp'] as num?,
      totalEgp: json['totalEgp'] as num?,
      reason: valid ? null : CouponReason.parse(json['reason'] as String?),
      errorCode: valid ? null : json['code'] as String?,
    );
  }
}

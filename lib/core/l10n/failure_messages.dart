import '../../features/promotions/domain/promotion.dart';
import '../network/failure.dart';
import '../config/brand_l10n.dart';
import '../config/support_phone.dart';
import 'generated/app_localizations.dart';

extension FailureMessage on AppLocalizations {
  /// The user-facing text for an API failure, keyed by its stable `code`.
  /// Unknown codes fall back to the server's localized `detail`.
  String failureMessage(Object error) {
    if (error is! Failure) return errUnknown;
    return switch (error.code) {
      Failure.network => errNetwork(brandName),
      'VALIDATION_FAILED' => errValidation,
      'OTP_INVALID' => errOtpInvalid,
      'OTP_EXPIRED' => errOtpExpired,
      'UNAUTHORIZED' => errUnauthorized,
      'FORBIDDEN' => errForbidden(brandName),
      'FEATURE_DISABLED' =>
        error.feature == 'patientSelfService'
            ? errSelfServiceDisabled
            : errFeatureDisabled,
      'NOT_FOUND' => errNotFound,
      'SLOT_TAKEN' => errSlotTaken,
      // A time that has gone is not a time somebody took: the patient is told to
      // pick a later one, and a slot of another doctor names the doctor.
      'SLOT_IN_PAST' => errSlotInPast,
      'SLOT_OTHER_DOCTOR' => errSlotOtherDoctor,
      'SLOT_UNAVAILABLE' => errSlotUnavailable,
      'CANCEL_WINDOW_PASSED' => errCancelWindow,
      'INVALID_TRANSITION' => errInvalidTransition,
      // The API names which cap was hit; the old single sentence stays as the
      // fallback for a server that does not send a reason yet.
      'BOOKING_LIMIT' => switch (error.reason) {
        'clinicLimit' => errBookingLimitClinic,
        'accountLimit' => errBookingLimitTotal,
        'sameDoctorDay' => errBookingLimitSameDay,
        _ => errBookingLimit,
      },
      'PHONE_IN_USE' => errPhoneInUse,
      // The API is out of database time (#276). Reads retry by themselves; a write
      // that gets here is one the person has to send again.
      'SERVICE_BUSY' => errServiceBusy,
      'RATE_LIMITED' =>
        error.retryAfter == null
            ? errRateLimited
            : errRateLimitedWait(_waitMinutes(error.retryAfter!)),
      'INTERNAL_ERROR' => errServer,
      'CLINIC_CLOSED' => errClinicClosed,
      // A refused coupon names why in `reason`; the four codes below are the
      // ones the API can send on their own, without a reason payload.
      'COUPON_INVALID' => couponReasonMessage(CouponReason.parse(error.reason)),
      'COUPON_EXPIRED' => couponCodeExpired,
      'COUPON_NOT_STARTED' => couponCodeNotStarted,
      'COUPON_EXHAUSTED' => couponCodeExhausted,
      'COUPON_ALREADY_USED' => couponCodeAlreadyUsed,
      // The coupon is only for a first booking, and this account has already
      // booked here (or anywhere, for a platform code). The backend sends it on
      // the booking itself, so it needs its own sentence.
      'COUPON_FIRST_BOOKING_ONLY' => couponCodeFirstBookingOnly,
      'ALREADY_REVIEWED' => errAlreadyReviewed,
      'NOT_REVIEWABLE' => errNotReviewable,
      'PAYMENT_NOT_ALLOWED' => errPaymentNotAllowed,
      'VIDEO_NOT_OPEN' => errVideoNotOpen,
      'ALREADY_WAITING' => errAlreadyWaiting,
      // The account has no name on the server, so the booking is refused until
      // the patient gives one.
      'PATIENT_NAME_REQUIRED' => errPatientNameRequired,
      // Deleting an account the server will not delete on its own is a support
      // errand, not a failure: name support, and give the number when the
      // clinic has a real one (the placeholder number never ships).
      'ACCOUNT_DELETE_REQUIRES_SUPPORT' =>
        hasSupportPhone
            // One left-to-right run inside the Arabic sentence (U+2066 … U+2069),
            // the same way the OTP screen prints the phone number.
            ? accountDeleteNeedsSupportPhone('\u2066$supportPhoneDisplay\u2069')
            : accountDeleteNeedsSupport,
      'PROVIDER_ERROR' => errProvider,
      _ when (error.detail ?? '').isNotEmpty => error.detail!,
      _ => errUnknown,
    };
  }

  /// Whole minutes, rounded up, so a wait under a minute never reads as zero.
  int _waitMinutes(Duration wait) =>
      wait.inSeconds <= 60 ? 1 : (wait.inSeconds / 60).ceil();

  /// Why a coupon code was refused, by the `code` the API names on
  /// `POST /coupons/validate`. Null for a code the app does not know, so the
  /// caller can fall back to the reason-based message or the generic one.
  String? couponCodeMessage(String? code) => switch (code) {
    'COUPON_EXPIRED' => couponCodeExpired,
    'COUPON_NOT_STARTED' => couponCodeNotStarted,
    'COUPON_EXHAUSTED' => couponCodeExhausted,
    'COUPON_ALREADY_USED' => couponCodeAlreadyUsed,
    'COUPON_FIRST_BOOKING_ONLY' => couponCodeFirstBookingOnly,
    _ => null,
  };

  /// Why a coupon code was refused (`reason` of `POST /coupons/validate`).
  String couponReasonMessage(CouponReason? reason) => switch (reason) {
    CouponReason.notFound => couponNotFound,
    // One sentence for an expired code, whether the API names the code or
    // only the reason: the wording the site uses.
    CouponReason.expired => couponCodeExpired,
    CouponReason.notStarted => couponNotStarted,
    CouponReason.exhausted => couponExhausted,
    CouponReason.perPatientLimit => couponPerPatient,
    CouponReason.notApplicable => couponNotApplicable,
    CouponReason.noPrice => couponNoPrice,
    _ => couponInvalid,
  };
}

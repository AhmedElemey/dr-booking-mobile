import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;

  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('COUPON_INVALID keeps the reason text, not a fixed sentence', () {
    const notFound = Failure(code: 'COUPON_INVALID', reason: 'NotFound');
    expect(ar.failureMessage(notFound), ar.couponNotFound);

    // One wording for an expired code, whichever field the API fills in.
    const expired = Failure(code: 'COUPON_INVALID', reason: 'Expired');
    expect(ar.failureMessage(expired), ar.couponCodeExpired);
    expect(ar.failureMessage(expired), 'انتهت صلاحية كود الخصم.');

    const notApplicable = Failure(
      code: 'COUPON_INVALID',
      reason: 'NotApplicable',
    );
    expect(ar.failureMessage(notApplicable), ar.couponNotApplicable);

    const noReason = Failure(code: 'COUPON_INVALID');
    expect(ar.failureMessage(noReason), ar.couponInvalid);
  });

  test('the four coupon codes the API sends on their own are translated', () {
    expect(
      ar.failureMessage(const Failure(code: 'COUPON_EXPIRED')),
      ar.couponCodeExpired,
    );
    expect(
      ar.failureMessage(const Failure(code: 'COUPON_NOT_STARTED')),
      ar.couponCodeNotStarted,
    );
    expect(
      ar.failureMessage(const Failure(code: 'COUPON_EXHAUSTED')),
      ar.couponCodeExhausted,
    );
    expect(
      ar.failureMessage(const Failure(code: 'COUPON_ALREADY_USED')),
      ar.couponCodeAlreadyUsed,
    );
  });

  test('a coupon that is only for a first booking says so', () {
    const firstOnly = Failure(code: 'COUPON_FIRST_BOOKING_ONLY');
    expect(ar.failureMessage(firstOnly), 'كود الخصم هذا لأول حجز فقط.');
    expect(en.failureMessage(firstOnly), en.couponCodeFirstBookingOnly);
    // The code is also what POST /coupons/validate answers with.
    expect(
      ar.couponCodeMessage('COUPON_FIRST_BOOKING_ONLY'),
      ar.couponCodeFirstBookingOnly,
    );
  });

  test('the English expiry sentence is the site wording', () {
    expect(en.couponCodeExpired, 'This coupon code has expired.');
    expect(ar.couponCodeExpired, 'انتهت صلاحية كود الخصم.');
  });

  test('an unknown code still falls back to the generic message', () {
    expect(
      ar.failureMessage(const Failure(code: 'SOMETHING_ELSE')),
      ar.errUnknown,
    );
  });

  test(
    'the coupon field falls back to the reason when the code is generic',
    () {
      final invalid = CouponValidation.fromJson('WELCOME10', const {
        'valid': false,
        'discountEgp': 0,
        'code': 'COUPON_INVALID',
        'reason': 'Expired',
      });
      expect(invalid.errorCode, 'COUPON_INVALID');
      expect(ar.couponCodeMessage(invalid.errorCode), isNull);
      expect(ar.couponReasonMessage(invalid.reason), ar.couponCodeExpired);

      final expired = CouponValidation.fromJson('WELCOME10', const {
        'valid': false,
        'code': 'COUPON_EXPIRED',
      });
      expect(ar.couponCodeMessage(expired.errorCode), ar.couponCodeExpired);
    },
  );
}

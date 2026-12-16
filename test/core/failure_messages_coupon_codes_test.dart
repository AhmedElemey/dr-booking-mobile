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

  test('COUPON_EXPIRED names the expiry, not a generic failure', () {
    const failure = Failure(code: 'COUPON_EXPIRED', statusCode: 409);
    expect(ar.failureMessage(failure), ar.couponExpired);
    expect(en.failureMessage(failure), en.couponExpired);
  });

  test('COUPON_INVALID keeps its reason-specific message', () {
    const notFound = Failure(code: 'COUPON_INVALID', reason: 'NotFound');
    expect(ar.failureMessage(notFound), ar.couponNotFound);

    const expired = Failure(code: 'COUPON_INVALID', reason: 'Expired');
    expect(ar.failureMessage(expired), ar.couponExpired);

    const noReason = Failure(code: 'COUPON_INVALID');
    expect(ar.failureMessage(noReason), ar.couponInvalid);
  });

  test('an unknown code still falls back to the generic message', () {
    const other = Failure(code: 'SOMETHING_ELSE');
    expect(ar.failureMessage(other), ar.errUnknown);
  });

  test('the coupon codes the API names map to their own messages', () {
    expect(ar.couponCodeMessage('COUPON_INVALID'), ar.couponCodeInvalid);
    expect(ar.couponCodeMessage('COUPON_EXPIRED'), ar.couponCodeExpired);
    expect(ar.couponCodeMessage('COUPON_NOT_STARTED'), ar.couponCodeNotStarted);
    expect(ar.couponCodeMessage('COUPON_EXHAUSTED'), ar.couponCodeExhausted);
    expect(ar.couponCodeMessage('COUPON_ALREADY_USED'), ar.couponCodeAlreadyUsed);
    expect(ar.couponCodeMessage('SOMETHING_ELSE'), isNull);
    expect(ar.couponCodeMessage(null), isNull);
  });

  test('an invalid coupon validation carries the error code from the API', () {
    final validation = CouponValidation.fromJson('WELCOME10', const {
      'valid': false,
      'discountEgp': 0,
      'code': 'COUPON_EXPIRED',
      'reason': 'Expired',
    });
    expect(validation.valid, isFalse);
    expect(validation.errorCode, 'COUPON_EXPIRED');
    expect(
      ar.couponCodeMessage(validation.errorCode),
      ar.couponCodeExpired,
    );
  });
}

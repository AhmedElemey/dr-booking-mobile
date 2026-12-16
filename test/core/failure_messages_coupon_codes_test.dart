import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';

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
}

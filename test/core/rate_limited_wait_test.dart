import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';

/// The API refuses a sixth code request inside an hour and says how long to
/// wait in a `Retry-After` header. The message has to repeat that number
/// instead of "wait a bit", which understates an hour-long wait.
void main() {
  Response<Map<String, dynamic>> refused(String? retryAfter) {
    final headers = Headers();
    if (retryAfter != null) headers.set('retry-after', retryAfter);
    return Response<Map<String, dynamic>>(
      requestOptions: RequestOptions(path: '/auth/otp/request'),
      statusCode: 429,
      headers: headers,
      data: {'code': 'RATE_LIMITED', 'detail': 'Too many requests'},
    );
  }

  Failure failureWith(String? retryAfter) => Failure.fromDio(
    DioException(
      requestOptions: RequestOptions(path: '/auth/otp/request'),
      response: refused(retryAfter),
    ),
  );

  test('the wait the server sent is read off the response', () {
    final failure = failureWith('754');
    expect(failure.code, 'RATE_LIMITED');
    expect(failure.retryAfter, const Duration(seconds: 754));
  });

  test('a refusal without the header carries no wait', () {
    expect(failureWith(null).retryAfter, isNull);
    expect(failureWith('not a number').retryAfter, isNull);
  });

  test('the message says the real wait in English and in Arabic', () {
    // 754 seconds is twelve and a half minutes, so a patient is told thirteen.
    final failure = failureWith('754');
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(en.failureMessage(failure), contains('13'));
    expect(ar.failureMessage(failure), contains('13'));
    expect(en.failureMessage(failure), isNot(en.errRateLimited));
    expect(ar.failureMessage(failure), isNot(ar.errRateLimited));
  });

  test('a wait under a minute still reads as one minute', () {
    final failure = failureWith('20');
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.failureMessage(failure), contains('1'));
  });

  test('a refusal with no header keeps the old wording', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.failureMessage(failureWith(null)), en.errRateLimited);
  });
}

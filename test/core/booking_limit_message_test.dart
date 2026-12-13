import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';

void main() {
  test('each booking cap is told apart, in both languages', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));

    Failure limit(String? reason) =>
        Failure(code: 'BOOKING_LIMIT', statusCode: 409, reason: reason);

    expect(en.failureMessage(limit('clinicLimit')), en.errBookingLimitClinic);
    expect(en.failureMessage(limit('accountLimit')), en.errBookingLimitTotal);
    expect(
      en.failureMessage(limit('sameDoctorDay')),
      en.errBookingLimitSameDay,
    );
    expect(ar.failureMessage(limit('clinicLimit')), ar.errBookingLimitClinic);
    expect(ar.failureMessage(limit('accountLimit')), ar.errBookingLimitTotal);
    expect(
      ar.failureMessage(limit('sameDoctorDay')),
      ar.errBookingLimitSameDay,
    );

    // Three different rules, three different sentences.
    final messages = {
      en.failureMessage(limit('clinicLimit')),
      en.failureMessage(limit('accountLimit')),
      en.failureMessage(limit('sameDoctorDay')),
    };
    expect(messages, hasLength(3));

    // A server that sends no reason (or one we do not know) keeps the old text.
    expect(en.failureMessage(limit(null)), en.errBookingLimit);
    expect(en.failureMessage(limit('somethingNew')), en.errBookingLimit);
  });
}

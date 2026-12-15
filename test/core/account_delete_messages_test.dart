import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';

void main() {
  const refusal = Failure(code: 'ACCOUNT_DELETE_REQUIRES_SUPPORT');

  test(
    'the support refusal names support and shows the number in Arabic',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('ar'));
      final message = l10n.failureMessage(refusal);

      expect(message, contains('كلّم الدعم'));
      expect(message, contains(Brand.supportPhone));
    },
  );

  test(
    'the support refusal names support and shows the number in English',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      final message = l10n.failureMessage(refusal);

      expect(message, contains('Call support'));
      expect(message, contains(Brand.supportPhone));
    },
  );

  test(
    'the deletion dialog promises only the visits the backend cancels',
    () async {
      final ar = await AppLocalizations.delegate.load(const Locale('ar'));
      expect(
        ar.deleteAccountBody,
        contains('هنلغي مواعيدك القادمة المؤكدة أو اللي مستنية تأكيد'),
      );
      expect(ar.deleteAccountBody, isNot(contains('وإلغاء مواعيدك القادمة')));

      final en = await AppLocalizations.delegate.load(const Locale('en'));
      expect(
        en.deleteAccountBody,
        contains('cancels your upcoming confirmed bookings'),
      );
    },
  );
}

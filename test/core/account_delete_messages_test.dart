import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/support_phone.dart';
import 'package:moonlight/core/l10n/failure_messages.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';

void main() {
  const refusal = Failure(code: 'ACCOUNT_DELETE_REQUIRES_SUPPORT');

  test(
    'the support refusal is fusha, names support and shows the number',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('ar'));
      final message = l10n.failureMessage(refusal);

      expect(message, contains('لم يُحذف حسابك.'));
      expect(message, contains('له سجل لدى العيادة'));
      expect(message, contains('اتصل بالدعم'));
      // One left-to-right run inside the Arabic sentence (U+2066 … U+2069).
      expect(message, contains('\u2066$supportPhoneDisplay\u2069'));
    },
  );

  test(
    'the support refusal names support and shows the number in English',
    () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      final message = l10n.failureMessage(refusal);

      expect(message, contains('Your account was not deleted'));
      expect(message, contains('clinic history'));
      expect(message, contains('Call support'));
      expect(message, contains(supportPhoneDisplay));
    },
  );

  test(
    'the deletion dialog promises only the visits the backend cancels',
    () async {
      final ar = await AppLocalizations.delegate.load(const Locale('ar'));
      expect(
        ar.deleteAccountBody,
        contains('وسنلغي مواعيدك القادمة المؤكدة أو التي بانتظار التأكيد'),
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

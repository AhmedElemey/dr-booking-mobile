import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/shared/widgets/error_view.dart';

// A page the clinic switched off is not a failure: it says so quietly, with no
// retry button to press against a switch that will stay off (Ahmed, Dec 17, 2026).
void main() {
  Future<void> pump(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: FeatureUnavailableView()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('says the service is not available, in Arabic', (tester) async {
    await pump(tester, const Locale('ar'));
    expect(find.byKey(const Key('featureUnavailable')), findsOneWidget);
    expect(find.textContaining('هذه الخدمة غير متاحة'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsNothing);
  });

  testWidgets('and the same in English', (tester) async {
    await pump(tester, const Locale('en'));
    expect(find.textContaining("isn't available right now"), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}

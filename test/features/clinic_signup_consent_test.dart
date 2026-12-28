import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/links/clinic_links.dart';
import 'package:moonlight/features/clinic_signup/presentation/clinic_signup_screen.dart';

/// The consent line carries the sentence always, and the link to the privacy
/// page only once the deployment has a real website domain: the template's
/// `drbooking.example` resolves to nothing, and a dead consent link is worse
/// than no link.
void main() {
  test('the template domain is not a real one', () {
    expect(Brand.websiteDomain, 'drbooking.example');
    expect(hasRealWebsiteDomain(), isFalse);
    expect(privacyPageUri(languageCode: 'ar'), isNull);
    expect(privacyPageUri(languageCode: 'en'), isNull);
  });

  test('a real domain gives the page in the reader’s language', () {
    expect(hasRealWebsiteDomain(domain: 'drbooking.com'), isTrue);
    expect(
      privacyPageUri(languageCode: 'ar', domain: 'drbooking.com').toString(),
      'https://drbooking.com/ar/privacy',
    );
    expect(
      privacyPageUri(languageCode: 'en', domain: 'drbooking.com').toString(),
      'https://drbooking.com/en/privacy',
    );
  });

  Future<void> pump(WidgetTester tester, Uri? uri) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: ClinicSignupConsent(privacyUri: uri, onOpenPrivacy: () {}),
      ),
    ),
  );

  testWidgets('without a real domain the sentence stays and the link goes', (
    tester,
  ) async {
    await pump(tester, null);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('signupConsent')), findsOneWidget);
    expect(find.byKey(const Key('signupPrivacyLink')), findsNothing);
  });

  testWidgets('with a real domain the link is there', (tester) async {
    await pump(tester, Uri.parse('https://drbooking.com/ar/privacy'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('signupConsent')), findsOneWidget);
    expect(find.byKey(const Key('signupPrivacyLink')), findsOneWidget);
  });
}

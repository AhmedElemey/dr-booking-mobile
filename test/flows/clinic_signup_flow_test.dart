import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// The «سجّل عيادتك» form: the banner opens it, the fields are checked, and a
/// good request reaches `POST /clinic-signups` and ends on the success message.
void main() {
  Future<void> openForm(WidgetTester tester) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(clinicSignup: true))],
    );
    await tester.tap(find.byKey(const Key('clinicSignupBanner')));
    await tester.pumpAndSettle();
  }

  Future<void> typeIn(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  /// The form is taller than a phone screen: the consent line and the button at
  /// the end are scrolled to, the way a person reaches them.
  Future<void> scrollToSubmit(WidgetTester tester) async {
    await tester.drag(
      find.byKey(const Key('signupForm')),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an empty form is refused before anything is sent', (
    tester,
  ) async {
    await openForm(tester);

    await scrollToSubmit(tester);
    await tapKey(tester, 'signupSubmit');

    expect(find.byKey(const Key('signupError')), findsOneWidget);
    expect(mockApiOf(tester).lastClinicSignupBody, isNull);
    // The consent sentence is on the form; the link waits for a real domain.
    expect(find.byKey(const Key('signupConsent')), findsOneWidget);
    expect(find.byKey(const Key('signupPrivacyLink')), findsNothing);
  });

  testWidgets('a filled form sends the request and shows the success message', (
    tester,
  ) async {
    await openForm(tester);

    await typeIn(tester, 'signupDoctorName', 'Dr. Test');
    await typeIn(tester, 'signupPhone', '01012345678');

    await tapKey(tester, 'signupSpecialty');
    await tester.tap(find.text('General Dentistry').last);
    await tester.pumpAndSettle();

    await typeIn(tester, 'signupClinicName', 'Test clinic');

    await tapKey(tester, 'signupGovernorate');
    await tester.tap(find.text('Cairo').last);
    await tester.pumpAndSettle();

    await tapKey(tester, 'signupCity');
    await tester.tap(find.text('Nasr City').last);
    await tester.pumpAndSettle();

    await typeIn(tester, 'signupSyndicateNumber', '12345');
    await scrollToSubmit(tester);
    await tapKey(tester, 'signupSubmit');

    expect(find.byKey(const Key('clinicSignupSuccess')), findsOneWidget);
    final body = mockApiOf(tester).lastClinicSignupBody!;
    expect(body['phone'], '+201012345678');
    expect(body['specialtyId'], 'sp-general');
    expect(body['governorateId'], 'g-cairo');
    expect(body['cityId'], 'c-nasr-city');
    expect(body['syndicateNumber'], '12345');
    expect(body['clinicNameAr'], 'Test clinic');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fixed_features.dart';
import '../support/pump_app.dart';

/// «هل أنت طبيب؟ سجّل عيادتك معنا.» — the banner is for a visitor or a patient
/// with no booking yet, only while the platform's `clinicSignup` switch is on,
/// and it stays closed once the visitor closes it.
void main() {
  testWidgets('a visitor sees the banner while the switch is on', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(clinicSignup: true))],
    );

    expect(find.byKey(const Key('clinicSignupBanner')), findsOneWidget);
    expect(
      find.text('Are you a doctor? Register your clinic with us.'),
      findsOneWidget,
    );
  });

  testWidgets('nothing shows while the switch is off', (tester) async {
    await pumpMoonlight(tester);

    expect(find.byKey(const Key('clinicSignupBanner')), findsNothing);
  });

  testWidgets('closing it keeps it closed on this device', (tester) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(clinicSignup: true))],
    );

    await tester.tap(find.byKey(const Key('clinicSignupBannerClose')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clinicSignupBanner')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('clinic_signup_banner_dismissed'), isTrue);
  });

  testWidgets('the form is not reachable while the switch is off', (
    tester,
  ) async {
    await pumpMoonlight(tester);

    // A deep link, not a tap: the router is what has to refuse it.
    containerOf(tester).read(routerProvider).go('/clinic-signup');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('signupDoctorName')), findsNothing);
    expect(find.byKey(const Key('searchField')), findsOneWidget);
  });

  testWidgets('a patient who has booked does not see it', (tester) async {
    await pumpMoonlight(
      tester,
      overrides: [featuresOverride((f) => f.copyWith(clinicSignup: true))],
    );
    // The home screen does not ask for a sign-in; the visits tab does.
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    await signInViaUi(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    // The demo patient has an upcoming visit, so the offer is not for them.
    expect(find.byKey(const Key('clinicSignupBanner')), findsNothing);
  });
}

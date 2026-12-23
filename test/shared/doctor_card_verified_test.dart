import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/shared/widgets/doctor_card.dart';

import '../support/fixed_features.dart';

Future<void> _pumpCard(WidgetTester tester, Doctor doctor) async {
  await tester.pumpWidget(
    ProviderScope(
      // The card carries the patient's favourite heart, so it reads the clinic's switches; the heart is off here.
      overrides: [featuresOverride((d) => d)],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: DoctorCard(doctor: doctor, onTap: () {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Doctor _doctor({bool verified = false}) => Doctor(
  id: 'doc-1',
  slug: 'mona-hassan',
  name: 'Dr. Mona Hassan',
  verified: verified,
);

void main() {
  // Doctor verification: the badge is the API's answer, so a doctor the
  // platform verified carries it and one it has not does not.
  testWidgets('a verified doctor carries the badge', (tester) async {
    await _pumpCard(tester, _doctor(verified: true));

    expect(find.byKey(const Key('verifiedBadge')), findsOneWidget);
    expect(find.text('موثّق'), findsOneWidget);
  });

  testWidgets('an unverified doctor carries no badge', (tester) async {
    await _pumpCard(tester, _doctor());

    expect(find.byKey(const Key('verifiedBadge')), findsNothing);
  });
}

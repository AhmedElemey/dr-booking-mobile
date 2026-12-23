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

Doctor _doctor({num? fee}) => Doctor(
  id: 'doc-1',
  slug: 'mona-hassan',
  name: 'Dr. Mona Hassan',
  consultationFeeEgp: fee,
);

void main() {
  // A doctor who hides his prices leaves the fee out, and the card must still
  // say where the price is instead of going silent (item 15).
  testWidgets('a hidden-price doctor shows where the price is', (tester) async {
    await _pumpCard(tester, _doctor());

    expect(find.text('السعر عند العيادة'), findsOneWidget);
    expect(find.textContaining('الكشف'), findsNothing);
    expect(find.textContaining('جنيه'), findsNothing);
  });

  testWidgets('a visible price keeps the consultation fee line', (
    tester,
  ) async {
    await _pumpCard(tester, _doctor(fee: 450));

    expect(find.textContaining('الكشف'), findsOneWidget);
    expect(find.textContaining('450'), findsOneWidget);
    expect(find.text('السعر عند العيادة'), findsNothing);
  });
}

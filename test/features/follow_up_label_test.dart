import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/config/clinic_features.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/appointments/presentation/appointment_extras.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';

import '../support/fixtures.dart';

/// F4.4: the follow-up line on a visit, with the clinic's switches set by the test.
Future<void> _pump(
  WidgetTester tester, {
  Map<String, dynamic>? json,
  bool followUpVisits = true,
  String locale = 'ar',
}) async {
  final appointment = Appointment.fromJson({
    ...appointmentJson(status: 'Completed'),
    ...?json,
  });
  final features = Brand.defaultFeatures.copyWith(
    followUpVisits: followUpVisits,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        featuresProvider.overrideWith(() => _Fixed(features)),
        clinicFeaturesProvider.overrideWith((ref, clinicId) async => features),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: FollowUpLine(appointment: appointment)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Fixed extends FeaturesController {
  _Fixed(this.features);

  final ClinicFeatures features;

  @override
  ClinicFeatures build() => features;

  @override
  Future<void> refresh() async {}
}

void main() {
  testWidgets('a visit the doctor asked to see again says when, in Arabic', (
    tester,
  ) async {
    await _pump(tester, json: {'followUpDays': 14, 'followUpOn': '2026-12-04'});

    expect(find.byKey(const Key('followUpLine')), findsOneWidget);
    // The interval the doctor said and the date the patient acts on, both.
    expect(find.textContaining('العودة بعد 14 يومًا'), findsOneWidget);
    // The Arabic locale writes the date in Arabic-Indic digits, so the year is checked in that form.
    expect(find.textContaining('٢٠٢٦'), findsOneWidget);
    expect(find.byKey(const Key('followUpBook')), findsOneWidget);
  });

  testWidgets('a visit with no follow-up renders nothing', (tester) async {
    await _pump(tester, json: {'followUpDays': null, 'followUpOn': null});

    expect(find.byKey(const Key('followUpLine')), findsNothing);
    expect(find.byKey(const Key('followUpBook')), findsNothing);
  });

  testWidgets(
    'with the switch off nothing renders, even when the date is there',
    (tester) async {
      await _pump(
        tester,
        json: {'followUpDays': 14, 'followUpOn': '2026-12-04'},
        followUpVisits: false,
      );

      expect(find.byKey(const Key('followUpLine')), findsNothing);
      expect(find.textContaining('ميعاد المتابعة'), findsNothing);
    },
  );

  testWidgets('the date reads in English when the app is in English', (
    tester,
  ) async {
    await _pump(
      tester,
      json: {'followUpDays': 7, 'followUpOn': '2026-11-27'},
      locale: 'en',
    );

    expect(find.textContaining('Back after 7 days'), findsOneWidget);
    expect(find.textContaining('Follow-up'), findsOneWidget);
    expect(find.textContaining('2026'), findsOneWidget);
  });

  testWidgets('no clinical text appears on the line', (tester) async {
    await _pump(tester, json: {'followUpDays': 14, 'followUpOn': '2026-12-04'});

    final text = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    for (final word in ['تشخيص', 'علاج', 'روشتة', 'Diagnosis', 'Treatment']) {
      expect(text.contains(word), isFalse, reason: word);
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/config/clinic_features.dart';
import 'package:moonlight/core/config/env.dart';
import 'package:moonlight/core/config/env_provider.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:moonlight/shared/widgets/appointment_card.dart';

import '../support/fixtures.dart';

/// A video appointment, so the card's video badge is the thing under test.
Map<String, dynamic> _videoAppointment() => {
  ...appointmentJson(),
  'mode': 'Video',
};

/// The card of one visit, with the platform answer and the clinic's own answer
/// set independently.
Future<void> _pumpCard(
  WidgetTester tester, {
  required bool platformVideo,
  required bool clinicVideo,
}) async {
  final appointment = Appointment.fromJson(_videoAppointment());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        featuresProvider.overrideWith(() => _Fixed(platformVideo)),
        clinicFeaturesProvider.overrideWith(
          (ref, clinicId) async =>
              Brand.defaultFeatures.copyWith(videoConsultation: clinicVideo),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: AppointmentCard(appointment: appointment, onTap: () {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Fixed extends FeaturesController {
  _Fixed(this.video);

  final bool video;

  @override
  ClinicFeatures build() =>
      Brand.defaultFeatures.copyWith(videoConsultation: video);

  @override
  Future<void> refresh() async {}
}

void main() {
  testWidgets('the card follows the clinic when it turns video on', (
    tester,
  ) async {
    await _pumpCard(tester, platformVideo: false, clinicVideo: true);
    expect(find.byKey(const Key('videoBadge')), findsOneWidget);
  });

  testWidgets('and follows it when it turns video off', (tester) async {
    await _pumpCard(tester, platformVideo: true, clinicVideo: false);
    expect(find.byKey(const Key('videoBadge')), findsNothing);
  });
}

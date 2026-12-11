import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/booking/presentation/booking_providers.dart';
import 'package:moonlight/features/booking/presentation/booking_success_screen.dart';

import '../../support/fixed_features.dart';
import '../../support/fixtures.dart';

/// The appointment the server returned, pinned so the screen reads a real one.
class _FixedLastBooking extends LastBookingController {
  _FixedLastBooking(this.value);

  final Appointment value;

  @override
  Appointment? build() => value;
}

Future<void> _pump(WidgetTester tester, String status) async {
  final appointment = Appointment.fromJson(appointmentJson(status: status));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        featuresOverride((f) => f),
        lastBookingProvider.overrideWith(() => _FixedLastBooking(appointment)),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const BookingSuccessScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // The copy follows the status the server returned, never a guess made before the request.
  testWidgets('a confirmed booking says it is confirmed', (tester) async {
    await _pump(tester, 'Confirmed');
    expect(find.text('تم تأكيد حجزك!'), findsOneWidget);
    expect(
      find.text('حجزك بانتظار تأكيد العيادة. سنخبرك بمجرد تأكيده.'),
      findsNothing,
    );
    expect(find.text('استلمنا حجزك'), findsNothing);
  });

  testWidgets('a pending booking says it waits for the clinic', (tester) async {
    await _pump(tester, 'Pending');
    expect(find.text('استلمنا حجزك'), findsOneWidget);
    expect(
      find.text('حجزك بانتظار تأكيد العيادة. سنخبرك بمجرد تأكيده.'),
      findsOneWidget,
    );
    expect(find.text('تم تأكيد حجزك!'), findsNothing);
  });
}

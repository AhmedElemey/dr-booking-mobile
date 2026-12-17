import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/clinic_features.dart';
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

/// The doctor hides his own prices, as the confirm screen decides before it books.
class _FixedPricesHidden extends LastBookingPricesHiddenController {
  _FixedPricesHidden(this.value);

  final bool value;

  @override
  bool build() => value;
}

Future<void> _pump(
  WidgetTester t,
  String status, {
  Locale? locale,
  Appointment? appointment,
  ClinicFeatures Function(ClinicFeatures)? features,
  bool pricesHidden = false,
}) async {
  final booked =
      appointment ?? Appointment.fromJson(appointmentJson(status: status));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        featuresOverride(features ?? (f) => f),
        lastBookingProvider.overrideWith(() => _FixedLastBooking(booked)),
        lastBookingPricesHiddenProvider.overrideWith(
          () => _FixedPricesHidden(pricesHidden),
        ),
      ],
      child: MaterialApp(
        locale: locale ?? const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const BookingSuccessScreen(),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  // The copy follows the status the server returned, never a guess made before the request.
  testWidgets('a confirmed booking says it is confirmed', (tester) async {
    await _pump(tester, 'Confirmed');
    expect(find.text('تم تأكيد حجزك!'), findsOneWidget);
    expect(
      find.text('حجزك بانتظار تأكيد العيادة. تابع حالة الحجز من «مواعيدي».'),
      findsNothing,
    );
    expect(find.text('استلمنا حجزك'), findsNothing);
  });

  testWidgets('a pending booking says it waits for the clinic', (tester) async {
    await _pump(tester, 'Pending');
    expect(find.text('استلمنا حجزك'), findsOneWidget);
    expect(
      find.text('حجزك بانتظار تأكيد العيادة. تابع حالة الحجز من «مواعيدي».'),
      findsOneWidget,
    );
    expect(find.text('تم تأكيد حجزك!'), findsNothing);
  });

  // English says the same thing without the Arabic quotation marks, which are not written in English.
  testWidgets('the English pending copy points at My appointments', (
    tester,
  ) async {
    const sentence =
        'Your booking is awaiting clinic confirmation. Follow the status in My appointments.';
    await _pump(tester, 'Pending', locale: const Locale('en'));
    expect(find.text(sentence), findsOneWidget);
  });

  // The appointment the API returns still carries the amounts, so a doctor who
  // hides his prices must not get a price or a total on the confirmation.
  testWidgets('a doctor who hides his prices gets the price-at-clinic line', (
    tester,
  ) async {
    // The price card sits below the fold of the default 800x600 window.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      'Confirmed',
      appointment: Appointment.fromJson({
        ...appointmentJson(status: 'Confirmed'),
        'priceEgp': 300,
        'discountEgp': 0,
        'totalEgp': 300,
      }),
      features: (f) => f.copyWith(onlinePayments: true),
      pricesHidden: true,
    );

    expect(find.text('السعر عند العيادة'), findsOneWidget);
    expect(find.text('السعر'), findsNothing);
    expect(find.text('الإجمالي'), findsNothing);
    expect(find.textContaining('جنيه'), findsNothing);
  });

  // The same appointment for a doctor who shows his prices keeps the card.
  testWidgets('a doctor who shows prices keeps the amount', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      'Confirmed',
      appointment: Appointment.fromJson({
        ...appointmentJson(status: 'Confirmed'),
        'priceEgp': 300,
        'discountEgp': 0,
        'totalEgp': 300,
      }),
      features: (f) => f.copyWith(onlinePayments: true),
    );

    expect(find.text('السعر'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('السعر عند العيادة'), findsNothing);
  });
}

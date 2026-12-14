import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:moonlight/features/appointments/domain/appointment.dart';
import 'package:moonlight/features/booking/presentation/calendar_link.dart';

import '../support/fixtures.dart';
import '../support/pump_app.dart';

/// Records what the app asks the platform to open instead of opening it.
class _RecordingLauncher extends UrlLauncherPlatform {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

Future<void> _bookAndLandOnSuccess(WidgetTester tester) async {
  await pumpMoonlight(tester);
  await tester.tap(find.byKey(const Key('specialty-sp-general')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dr. Mona Hassan'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bookAppointment')));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(ChoiceChip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('continueToConfirm')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('confirmBooking')));
  await tester.pumpAndSettle();
  await signInViaUi(tester);
  await tester.tap(find.byKey(const Key('confirmBooking')));
  await tester.pumpAndSettle();
  expect(find.text('You are booked!'), findsOneWidget);
}

void main() {
  test('the calendar link names the visit and the clinic', () {
    final appointment = Appointment.fromJson(appointmentJson());
    final uri = calendarUri(
      appointment,
      title: 'Appointment with Dr. Mona Hassan',
    );
    expect(uri.queryParameters['text'], 'Appointment with Dr. Mona Hassan');
    final details = uri.queryParameters['details']!;
    expect(details, contains('Dr. Mona Hassan'));
    expect(details, contains('Check-up'));
    expect(details, contains('Nile Smile'));
  });

  testWidgets('Add to calendar names the appointment, not the app', (
    tester,
  ) async {
    final launcher = _RecordingLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);

    await _bookAndLandOnSuccess(tester);
    await tester.tap(find.byKey(const Key('addToCalendar')));
    await tester.pumpAndSettle();

    expect(launcher.opened, hasLength(1));
    final uri = Uri.parse(launcher.opened.single);
    final title = uri.queryParameters['text']!;
    final details = uri.queryParameters['details']!;

    // The event says which visit it is: the doctor, never the app's name.
    expect(title, 'Appointment with Dr. Mona Hassan');
    expect(title, isNot('Dr-booking'));
    expect(details, contains('Dr. Mona Hassan'));
    expect(details, isNot(contains('Dr-booking')));
    // The times are still the visit's.
    expect(uri.queryParameters['dates'], isNotEmpty);
  });
}

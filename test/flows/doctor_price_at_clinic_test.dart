import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/router/app_router.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/presentation/doctor_providers.dart';

import '../support/pump_app.dart';

const _slug = 'hidden-price';

/// A doctor who hides his own prices and lists no services at all: the page
/// still has to say where the price is instead of dropping the line.
final _doctor = Doctor(
  id: 'doc-hidden-price',
  slug: _slug,
  name: 'Dr. Hidden Price',
);

void main() {
  testWidgets('a doctor with a hidden price still shows the price line', (
    tester,
  ) async {
    await pumpMoonlight(
      tester,
      overrides: [doctorProvider(_slug).overrideWith((ref) async => _doctor)],
    );
    containerOf(tester).read(routerProvider).go('/doctors/$_slug');
    await tester.pumpAndSettle();

    expect(find.text('Dr. Hidden Price'), findsOneWidget);
    expect(find.text('Price at the clinic'), findsOneWidget);
  });

  testWidgets('the hidden-price line reads in Arabic too', (tester) async {
    await pumpMoonlight(
      tester,
      language: 'ar',
      overrides: [doctorProvider(_slug).overrideWith((ref) async => _doctor)],
    );
    containerOf(tester).read(routerProvider).go('/doctors/$_slug');
    await tester.pumpAndSettle();

    expect(find.text('السعر عند العيادة'), findsOneWidget);
  });
}

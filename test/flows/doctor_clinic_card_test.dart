import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/config/brand.g.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/clinic_config/presentation/features_controller.dart';
import 'package:moonlight/features/doctor/domain/doctor.dart';
import 'package:moonlight/features/doctor/presentation/doctor_profile_screen.dart';
import 'package:moonlight/features/doctor/presentation/doctor_providers.dart';
import 'package:moonlight/shared/domain/clinic.dart';

import '../support/fixed_features.dart';

const _slug = 'dr-clinic-card';
const _clinicName = 'Smile Care Clinic';
const _shortAddress = 'القاهرة، مصر';
const _longAddress =
    '١٢ شارع مصطفى النحاس، مدينة نصر، الدور الرابع، عيادة الأسنان، أمام مسجد '
    'النور، القاهرة، مصر';

Doctor _doctor(String address) => Doctor(
  id: 'doc-clinic-card',
  slug: _slug,
  name: 'Dr. Clinic Card',
  clinic: Clinic(
    id: 'clinic-1',
    slug: 'smile-care',
    name: _clinicName,
    address: address,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required Locale locale,
  required String address,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        doctorProvider(_slug).overrideWith((ref) async => _doctor(address)),
        featuresProvider.overrideWith(
          () => FixedFeatures(Brand.defaultFeatures),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const DoctorProfileScreen(slug: _slug),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inRow(String rowKey, Finder matching) =>
    find.descendant(of: find.byKey(Key(rowKey)), matching: matching);

/// The card holds two rows of one shape: the name row and the address row.
void _expectOneShape(WidgetTester tester, {required bool rtl}) {
  final nameRow = tester.getRect(find.byKey(const Key('openClinicPage')));
  final addressRow = tester.getRect(find.byKey(const Key('openClinicMap')));

  // Each row is a tap target of its own.
  expect(nameRow.height, greaterThanOrEqualTo(48));
  expect(addressRow.height, greaterThanOrEqualTo(48));

  // The clinic icon sits before the name, at the address icon's size.
  final clinicIcon = tester.getRect(
    _inRow('openClinicPage', find.byIcon(Icons.business_outlined)),
  );
  final pinIcon = tester.getRect(
    _inRow('openClinicMap', find.byIcon(Icons.place_outlined)),
  );
  expect(clinicIcon.width, 18);
  expect(pinIcon.width, 18);
  expect(clinicIcon.height, 18);
  expect(pinIcon.height, 18);
  expect(clinicIcon.left, moreOrLessEquals(pinIcon.left, epsilon: 0.5));

  // The chevron and the directions icon share one column.
  final chevron = tester.getRect(
    _inRow('openClinicPage', find.byIcon(Icons.chevron_right)),
  );
  final directions = tester.getRect(
    _inRow('openClinicMap', find.byIcon(Icons.directions_outlined)),
  );
  expect(chevron.width, 18);
  expect(directions.width, 18);
  if (rtl) {
    expect(chevron.left, moreOrLessEquals(directions.left, epsilon: 0.5));
  } else {
    expect(chevron.right, moreOrLessEquals(directions.right, epsilon: 0.5));
  }

  // The name and the address start on the same line.
  final name = tester.getRect(find.text(_clinicName));
  final address = tester.getRect(find.text(_shortAddress));
  if (rtl) {
    expect(name.right, moreOrLessEquals(address.right, epsilon: 0.5));
  } else {
    expect(name.left, moreOrLessEquals(address.left, epsilon: 0.5));
  }
}

void main() {
  testWidgets('Arabic: the two clinic rows share one shape', (tester) async {
    await _pump(tester, locale: const Locale('ar'), address: _shortAddress);
    _expectOneShape(tester, rtl: true);

    // With a one-line address the two rows are the same height.
    expect(
      tester.getRect(find.byKey(const Key('openClinicPage'))).height,
      moreOrLessEquals(
        tester.getRect(find.byKey(const Key('openClinicMap'))).height,
        epsilon: 0.5,
      ),
    );
  });

  testWidgets('English: the two clinic rows share one shape', (tester) async {
    await _pump(tester, locale: const Locale('en'), address: _shortAddress);
    _expectOneShape(tester, rtl: false);
  });

  testWidgets('a long address wraps without moving either icon', (
    tester,
  ) async {
    await _pump(tester, locale: const Locale('ar'), address: _longAddress);

    final longRow = tester.getRect(find.byKey(const Key('openClinicMap')));
    expect(longRow.height, greaterThan(48));

    // The icons stay where the name row puts them, whatever the address does.
    final clinicIcon = tester.getRect(
      _inRow('openClinicPage', find.byIcon(Icons.business_outlined)),
    );
    final pin = tester.getRect(
      _inRow('openClinicMap', find.byIcon(Icons.place_outlined)),
    );
    final chevron = tester.getRect(
      _inRow('openClinicPage', find.byIcon(Icons.chevron_right)),
    );
    final directions = tester.getRect(
      _inRow('openClinicMap', find.byIcon(Icons.directions_outlined)),
    );
    expect(pin.left, moreOrLessEquals(clinicIcon.left, epsilon: 0.5));
    expect(directions.left, moreOrLessEquals(chevron.left, epsilon: 0.5));

    // Both icons stay inside the row they belong to.
    expect(pin.top, greaterThanOrEqualTo(longRow.top));
    expect(directions.bottom, lessThanOrEqualTo(longRow.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('at the 1.6x text cap the rows still line up', (tester) async {
    await _pump(
      tester,
      locale: const Locale('ar'),
      address: _shortAddress,
      textScale: 1.6,
    );
    final nameRow = tester.getRect(find.byKey(const Key('openClinicPage')));
    final addressRow = tester.getRect(find.byKey(const Key('openClinicMap')));
    expect(nameRow.height, greaterThanOrEqualTo(48));
    expect(addressRow.height, greaterThanOrEqualTo(48));

    final chevron = tester.getRect(
      _inRow('openClinicPage', find.byIcon(Icons.chevron_right)),
    );
    final directions = tester.getRect(
      _inRow('openClinicMap', find.byIcon(Icons.directions_outlined)),
    );
    expect(chevron.left, moreOrLessEquals(directions.left, epsilon: 0.5));
    expect(tester.takeException(), isNull);
  });
}

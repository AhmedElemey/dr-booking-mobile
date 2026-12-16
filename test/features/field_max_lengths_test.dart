import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/family/presentation/family_screen.dart';
import 'package:moonlight/features/promotions/presentation/coupon_field.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('the coupon field stops at the 20 characters a code can have', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: _app(
          CouponField(doctorId: 'd1', serviceId: null, onChanged: (_, _) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const Key('couponField')),
    );
    expect(field.maxLength, 20);
  });

  testWidgets(
    'the family name field stops at the 100 characters the API accepts',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => TextButton(
                  onPressed: () => showFamilyMemberSheet(context, ref),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(
        find.byKey(const Key('familyNameField')),
      );
      expect(field.maxLength, 100);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/features/reviews/domain/review.dart';
import 'package:moonlight/shared/widgets/rating_stars.dart';

/// "★ 4.8 (126)" sits inside the doctor card's row. At a 2x system text size it
/// was wider than the row and the badge overflowed to the right.
void main() {
  testWidgets('the rating badge fits a narrow row at 2x text', (tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: RatingBadge(
                rating: DoctorRating(average: 4.8, count: 126),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'the badge must fit the row at 2x text',
    );
  });
}

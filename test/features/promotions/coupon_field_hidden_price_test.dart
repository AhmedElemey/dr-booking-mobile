import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:moonlight/core/l10n/generated/app_localizations.dart';
import 'package:moonlight/core/network/failure.dart';
import 'package:moonlight/features/promotions/data/promotions_repository.dart';
import 'package:moonlight/features/promotions/domain/promotion.dart';
import 'package:moonlight/features/promotions/presentation/coupon_field.dart';

/// The API answers a working code with no amount while the clinic hides prices.
class _NoAmountCoupon extends PromotionsRepository {
  _NoAmountCoupon() : super(Dio());

  @override
  ApiResult<CouponValidation> validate(
    String code, {
    required String doctorId,
    String? serviceId,
  }) async => right(CouponValidation(code: code, valid: true));
}

/// The same code with prices on: the amount is there.
class _AmountCoupon extends PromotionsRepository {
  _AmountCoupon() : super(Dio());

  @override
  ApiResult<CouponValidation> validate(
    String code, {
    required String doctorId,
    String? serviceId,
  }) async => right(
    CouponValidation(code: code, valid: true, discountEgp: 100, totalEgp: 350),
  );
}

Future<void> _pump(WidgetTester tester, PromotionsRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [promotionsRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: CouponField(
            doctorId: 'd1',
            serviceId: 'sv1',
            onChanged: (code, validation) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('couponField')), 'SMILE100');
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

void main() {
  // A hidden price keeps the discount hidden too: no amount, and never a zero.
  testWidgets('a coupon on a hidden price says it applied, with no amount', (
    tester,
  ) async {
    await _pump(tester, _NoAmountCoupon());

    final message = tester.widget<Text>(find.byKey(const Key('couponMessage')));
    expect(message.data, 'تم تطبيق الخصم.');
    expect(message.data, isNot(contains('جنيه')));
  });

  testWidgets('a coupon on a visible price keeps the amount', (tester) async {
    await _pump(tester, _AmountCoupon());

    final message = tester.widget<Text>(find.byKey(const Key('couponMessage')));
    expect(message.data, contains('جنيه'));
    expect(message.data, contains('100'));
  });
}

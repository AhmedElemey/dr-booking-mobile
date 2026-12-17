import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/failure.dart';
import '../data/promotions_repository.dart';
import '../domain/promotion.dart';

/// A clinic's own offers, for its page; localized, so reloads on language change.
final promotionsProvider = FutureProvider.autoDispose<List<Promotion>>((ref) {
  ref.watch(localeProvider);
  return ref.watch(promotionsRepositoryProvider).offers().unwrap();
});

/// The home screen's offers: only the ones the console approved, in its order.
final homePromotionsProvider = FutureProvider.autoDispose<List<Promotion>>((
  ref,
) {
  ref.watch(localeProvider);
  return ref.watch(promotionsRepositoryProvider).homeOffers().unwrap();
});

/// A code the patient picked from an offer, with the clinic it belongs to: a
/// code works only at its own clinic, so the confirm step may only start with
/// it when the doctor being booked is in that clinic.
class SelectedCoupon {
  const SelectedCoupon({required this.code, this.clinicId});

  final String code;
  final String? clinicId;
}

/// Whether a picked code may be pre-filled for a doctor in [clinicId]. A code
/// with no clinic (older payloads) keeps the old behaviour.
bool couponAppliesToClinic(SelectedCoupon? saved, String? clinicId) =>
    saved != null && (saved.clinicId == null || saved.clinicId == clinicId);

class SelectedCouponController extends Notifier<SelectedCoupon?> {
  @override
  SelectedCoupon? build() => null;

  void select(String code, {String? clinicId}) =>
      state = SelectedCoupon(code: code, clinicId: clinicId);

  void clear() => state = null;
}

final selectedCouponProvider =
    NotifierProvider<SelectedCouponController, SelectedCoupon?>(
      SelectedCouponController.new,
    );

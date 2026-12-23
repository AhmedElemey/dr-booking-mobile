import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/failure.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/favorites_repository.dart';
import '../domain/favorite_doctor.dart';

/// The patient's favourite doctors, auto-disposed with the screens that show
/// them: coming back to the list asks the API again rather than trusting a copy.
/// It belongs to the account, so another account signing in asks again too.
final favoritesProvider = FutureProvider.autoDispose<List<FavoriteDoctor>>((
  ref,
) {
  ref.watch(authControllerProvider.select((auth) => auth.value?.id));
  return ref.watch(favoritesRepositoryProvider).list().unwrap();
});

/// The ids alone, for the heart on a card: one set lookup per card instead of a
/// scan of the whole list. Null for a guest: he has no list, so the API is not
/// asked and no heart is drawn.
final favoriteIdsProvider = FutureProvider.autoDispose<Set<String>?>((
  ref,
) async {
  final userId = await ref.watch(
    authControllerProvider.selectAsync((user) => user?.id),
  );
  if (userId == null) return null;
  final list = await ref.watch(favoritesProvider.future);
  return {for (final favorite in list) favorite.doctorId};
});

/// Saves or removes one doctor, then refreshes the list.
///
/// The heart flips when the server has answered, never before: a save that
/// failed must not leave a filled heart over a doctor the patient does not
/// follow. Returns null when the server took the change, and the [Failure] when
/// it did not, so the screen can show the server's own reason.
class FavoriteToggle {
  FavoriteToggle(this._ref);

  final Ref _ref;

  Future<Failure?> toggle(String doctorId, {required bool isFavorite}) async {
    final repository = _ref.read(favoritesRepositoryProvider);
    final result = isFavorite
        ? await repository.remove(doctorId)
        : await repository.save(doctorId);
    final failure = result.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) {
      return failure;
    }

    _ref.invalidate(favoritesProvider);
    return null;
  }
}

final favoriteToggleProvider = Provider<FavoriteToggle>(FavoriteToggle.new);

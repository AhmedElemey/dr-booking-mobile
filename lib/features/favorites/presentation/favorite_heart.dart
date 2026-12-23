import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/network/failure.dart';
import 'favorites_providers.dart';

/// The heart on a doctor, wherever he is shown: filled when he is one of the
/// patient's favourites, and gone entirely while the clinic's `favoriteDoctors`
/// switch is off — a switch that is off must not leave a button that answers
/// FEATURE_DISABLED (F9.2).
///
/// The heart flips when the server has answered, not on the tap: a save that
/// failed must not leave a filled heart over a doctor the patient does not
/// follow, so a failure says so instead of pretending.
class FavoriteHeart extends ConsumerWidget {
  const FavoriteHeart({
    super.key,
    required this.doctorId,
    required this.enabled,
  });

  final String doctorId;

  /// Whether this doctor's own clinic lets patients save its doctors.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(favoriteIdsProvider).asData?.value;
    // A guest has no favourites, or nothing is known yet: no heart rather than an empty one that would flip
    // under the patient's finger when the list arrives.
    if (favorites == null) {
      return const SizedBox.shrink();
    }

    final isFavorite = favorites.contains(doctorId);
    return IconButton(
      tooltip: isFavorite ? l10n.favoriteRemove : l10n.favoriteAdd,
      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
      onPressed: () async {
        final messenger = ScaffoldMessenger.maybeOf(context);
        final failure = await ref
            .read(favoriteToggleProvider)
            .toggle(doctorId, isFavorite: isFavorite);
        if (failure != null) {
          messenger?.showSnackBar(
            SnackBar(content: Text(_messageFor(failure, l10n))),
          );
        }
      },
    );
  }

  /// The server's own reason when it sent one — a 409 for the 101st favourite or
  /// a doctor the clinic has not published answers with MSA catalog text — and
  /// the generic line only when nothing was reached or nothing was said.
  static String _messageFor(Failure failure, AppLocalizations l10n) {
    final unreachable =
        failure.code == Failure.network || failure.code == Failure.unknown;
    final serverSays = failure.detail?.trim();
    if (unreachable || serverSays == null || serverSays.isEmpty) {
      return l10n.favoriteFailed;
    }
    return serverSays;
  }
}

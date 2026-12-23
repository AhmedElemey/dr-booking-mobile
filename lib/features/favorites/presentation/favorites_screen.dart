import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../shared/widgets/doctor_avatar.dart';
import '../../../shared/widgets/error_view.dart';
import '../domain/favorite_doctor.dart';
import 'favorite_heart.dart';
import 'favorites_providers.dart';

/// The doctors the patient saved, newest first, with a way back to each one.
///
/// The empty state is a real answer, not a blank screen: it says what a
/// favourite is and where to find one, because a patient who has never used the
/// heart has no reason to know it exists (F9.2).
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(favoritesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle)),
      body: favorites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(favoritesProvider),
        ),
        data: (doctors) => doctors.isEmpty
            ? _Empty(l10n: l10n)
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(favoritesProvider),
                child: ListView.separated(
                  padding: const EdgeInsetsDirectional.all(16),
                  itemCount: doctors.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      _FavoriteTile(favorite: doctors[index]),
                ),
              ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.favorite});

  final FavoriteDoctor favorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final fee = favorite.consultationFeeEgp;
    final details = <String>[
      ?favorite.specialtyName,
      ?favorite.clinicName,
      // The fee follows the public catalog's rule: present only while the doctor shows his prices.
      if (fee != null && fee.isFinite) l10n.priceEgp(fee),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: Key('favorite-${favorite.doctorId}'),
        leading: DoctorAvatar(name: favorite.name, photoUrl: favorite.photoUrl),
        title: Text(
          favorite.name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: details.isEmpty ? null : Text(details.join(' · ')),
        // Always on here: the row is already saved, and removing it works
        // whatever the clinic's switch says now.
        trailing: FavoriteHeart(doctorId: favorite.doctorId, enabled: true),
        // A doctor without a slug cannot be opened; the row still shows who he
        // is, and the heart still works.
        onTap: favorite.slug == null
            ? null
            : () => context.push('/doctors/${favorite.slug}'),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.favoritesEmpty,
              key: const Key('favoritesEmpty'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.favoritesEmptyHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

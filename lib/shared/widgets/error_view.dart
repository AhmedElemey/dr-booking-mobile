import 'package:flutter/material.dart';

import '../../core/l10n/failure_messages.dart';
import '../../core/network/failure.dart';
import '../../core/l10n/generated/app_localizations.dart';

/// A centered failure message with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.title});

  final Object error;
  final VoidCallback? onRetry;

  /// What failed, in the screen's own words ("could not load the times").
  /// Shown above the failure's own text so a failed fetch never reads like an
  /// empty list with a button under it.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            if (title != null) ...[
              Text(
                title!,
                key: const Key('errorTitle'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
            ],
            Text(
              l10n.failureMessage(error),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, 44),
                ),
                child: Text(l10n.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Full-area spinner.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// An icon + message for empty lists.
/// The failure a page shows, or the quiet "not available" state when the clinic
/// has switched the page off: a switch that is off is not a failed fetch, so it
/// gets no retry button (Ahmed, Dec 17, 2026).
class FeatureAwareErrorView extends StatelessWidget {
  const FeatureAwareErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error;
    if (failure is Failure && failure.code == 'FEATURE_DISABLED') {
      return const FeatureUnavailableView();
    }
    return ErrorView(error: error, onRetry: onRetry);
  }
}

/// A page the clinic has switched off: nothing failed, so it says so in the
/// empty style instead of an error with a retry button (Ahmed, Dec 17, 2026).
class FeatureUnavailableView extends StatelessWidget {
  const FeatureUnavailableView({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      key: const Key('featureUnavailable'),
      icon: Icons.info_outline,
      message: AppLocalizations.of(context).errFeatureDisabled,
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.search_off,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: scheme.outline),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

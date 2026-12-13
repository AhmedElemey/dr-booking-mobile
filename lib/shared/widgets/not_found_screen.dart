import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';

/// Shown instead of the router's debug page when an address matches no screen.
/// A mistyped or dead link used to say "Page Not Found / GoException: no routes
/// for location" in English whatever language the app was in, and named an
/// internal exception class. This says the same thing in the patient's
/// language, offers the way back, and carries nothing internal.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('notFoundScreen'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.explore_off_outlined,
                size: 72,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.notFoundTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.notFoundBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                key: const Key('notFoundHome'),
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home_outlined),
                label: Text(l10n.backToHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

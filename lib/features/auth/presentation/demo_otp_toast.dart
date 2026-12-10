import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/config/env_provider.dart';
import '../../../core/l10n/generated/app_localizations.dart';

/// Debug fixture only. Do not copy the code, store it, or pass it in the route.
void showDemoOtpToast(BuildContext context, WidgetRef ref, String? code) {
  if (code == null || ref.read(envProvider).flavor != AppFlavor.dev) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).demoOtpCode(code)),
        duration: const Duration(seconds: 12),
      ),
    );
}

import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// A small tinted label, like the appointment status chip.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.tone = AppTones.info,
    this.icon,
    this.dot = false,
  });

  final String label;
  final AppTone tone;
  final IconData? icon;

  /// A round dot before the text, as the status chips have.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tone.dot,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 8),
              ),
              const SizedBox(width: AppSpacing.sm - 1),
            ],
            if (icon != null) ...[
              Icon(icon, size: 14, color: tone.fg),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: tone.fg, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

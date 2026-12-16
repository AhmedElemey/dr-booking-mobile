import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_tokens.dart';
import 'clinic_chip.dart';

/// Under the app bar of the booking steps: the doctor with the clinic chip,
/// "Step 2 of 3", and a 4px progress bar.
class BookingStepHeader extends StatelessWidget implements PreferredSizeWidget {
  const BookingStepHeader({
    super.key,
    required this.step,
    required this.doctorName,
    this.clinicName,
    this.clinicSubtitle,
    this.total = 3,
  });

  final int step;
  final int total;
  final String doctorName;
  final String? clinicName;
  final String? clinicSubtitle;

  @override
  Size get preferredSize => const Size.fromHeight(84);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      height: preferredSize.height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.screen,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        doctorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (clinicName != null)
                        ClinicChip(
                          key: const Key('stepClinic'),
                          name: clinicName!,
                          subtitle: clinicSubtitle,
                        ),
                    ],
                  ),
                ),
                Text(
                  l10n.stepOf(step, total),
                  key: const Key('stepLabel'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Decorative: "Step 2 of 3" is already written beside the doctor's
          // name, and a screen reader announced this bar as a bare "67".
          ExcludeSemantics(
            child: LinearProgressIndicator(
              key: const Key('stepProgress'),
              value: step / total,
              minHeight: 4,
              backgroundColor: AppColors.border,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

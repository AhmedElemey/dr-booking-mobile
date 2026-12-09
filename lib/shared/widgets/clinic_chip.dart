import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env_provider.dart';
import '../../core/theme/app_tokens.dart';

/// The API sends an uploaded logo or cover as a path under its own host; a full
/// URL is used as it comes. Null when there is no image.
String? resolveImageUrl(String origin, String? value) {
  if (value == null || value.isEmpty) return null;
  return value.startsWith('http') ? value : '$origin$value';
}

/// A clinic's logo in a rounded square. Without a logo (or when it fails to
/// load) a grey block with the clinic's first letter stands in.
class ClinicLogo extends ConsumerWidget {
  const ClinicLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = AppSizes.clinicLogo,
  });

  final String name;
  final String? logoUrl;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = resolveImageUrl(ref.watch(envProvider).apiBaseUrl, logoUrl);
    final initial = name.trim().isEmpty
        ? ''
        : String.fromCharCode(name.trim().runes.first);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: AppColors.placeholder,
      child: Text(
        initial,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.inkSoft,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.4,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.25),
      child: url == null
          ? fallback
          : Image.network(
              url,
              key: const Key('clinicLogo'),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
  }
}

/// The clinic's logo and name in one line: the clinic identity shown inside
/// content (a doctor card, an appointment). Never used as the app brand.
class ClinicChip extends StatelessWidget {
  const ClinicChip({
    super.key,
    required this.name,
    this.logoUrl,
    this.onTap,
    this.subtitle,
  });

  final String name;
  final String? logoUrl;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => _chip(
        context,
        theme,
        // The logo alone is wider than the space a squeezed card leaves for the
        // chip, so drop it rather than overflow.
        showLogo: constraints.maxWidth >= 64,
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    ThemeData theme, {
    required bool showLogo,
  }) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLogo) ...[
          ClinicLogo(name: name, logoUrl: logoUrl, size: 28),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return InkWell(
      key: const Key('clinicChip'),
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: row,
    );
  }
}

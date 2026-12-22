import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// How much smaller the app draws everything than Material's defaults: one
/// number for the text theme and for the icons that take their size from the
/// theme, so the whole app shrinks together instead of a screen at a time.
///
/// A size written into a widget (an 18px pin inside a row, a chip's own size)
/// is a deliberate choice for that spot and stays as it is; the system text
/// scale still multiplies whatever this produces, and the app still caps that
/// at [maxTextScale].
const appTypeScale = 0.85;

/// The text theme with every size this app draws multiplied by [appTypeScale].
/// A style that names no size keeps Material's own default, which is what the
/// theme would have drawn before.
TextTheme scaledTextTheme(TextTheme base) {
  TextStyle? scaled(TextStyle? style) => style?.fontSize == null
      ? style
      : style!.copyWith(fontSize: style.fontSize! * appTypeScale);
  return base.copyWith(
    displayLarge: scaled(base.displayLarge),
    displayMedium: scaled(base.displayMedium),
    displaySmall: scaled(base.displaySmall),
    headlineLarge: scaled(base.headlineLarge),
    headlineMedium: scaled(base.headlineMedium),
    headlineSmall: scaled(base.headlineSmall),
    titleLarge: scaled(base.titleLarge),
    titleMedium: scaled(base.titleMedium),
    titleSmall: scaled(base.titleSmall),
    bodyLarge: scaled(base.bodyLarge),
    bodyMedium: scaled(base.bodyMedium),
    bodySmall: scaled(base.bodySmall),
    labelLarge: scaled(base.labelLarge),
    labelMedium: scaled(base.labelMedium),
    labelSmall: scaled(base.labelSmall),
  );
}

/// The platform's Material 3 theme: teal Dr-booking primary, Cairo text, white
/// cards on a pale background.
ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.primaryDark,
    onSecondary: AppColors.onPrimary,
    secondaryContainer: AppColors.primaryTint,
    onSecondaryContainer: AppColors.primaryDark,
    tertiary: AppColors.warning,
    onTertiary: AppColors.onPrimary,
    tertiaryContainer: AppColors.warningSoft,
    onTertiaryContainer: AppColors.warning,
    error: AppColors.danger,
    onError: AppColors.onPrimary,
    errorContainer: AppColors.dangerSoft,
    onErrorContainer: AppColors.danger,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    outline: AppColors.inputBorder,
    outlineVariant: AppColors.border,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.primaryTint,
    surfaceContainerHighest: AppColors.primaryTint,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: appFontFamily,
    scaffoldBackgroundColor: scheme.surface,
  );
  final shapeCta = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  final shapeSecondary = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  );
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: BorderSide(color: color),
  );
  return base.copyWith(
    textTheme: scaledTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    // Every icon that does not name its own size follows these two.
    iconTheme: const IconThemeData(size: 24 * appTypeScale),
    primaryIconTheme: const IconThemeData(size: 24 * appTypeScale),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontFamily: appFontFamily,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      height: AppSizes.navHeight,
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: appFontFamily,
          fontSize: 12 * appTypeScale,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : AppColors.inkSoft,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    listTileTheme: const ListTileThemeData(iconColor: AppColors.primary),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: border(AppColors.inputBorder),
      enabledBorder: border(AppColors.inputBorder),
      focusedBorder: border(AppColors.primary),
      hintStyle: const TextStyle(color: AppColors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.button),
        shape: shapeCta,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.disabled,
        textStyle: TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 16 * appTypeScale,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.buttonSecondary),
        shape: shapeSecondary,
        side: const BorderSide(color: AppColors.border),
        textStyle: const TextStyle(
          fontFamily: appFontFamily,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primarySoft,
      side: const BorderSide(color: AppColors.border),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        fontFamily: appFontFamily,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surface,
        selectedBackgroundColor: AppColors.primarySoft,
        selectedForegroundColor: AppColors.primaryDark,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.primaryDark,
      unselectedLabelColor: AppColors.inkSoft,
      indicatorColor: AppColors.primary,
      dividerColor: AppColors.border,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
  );
}

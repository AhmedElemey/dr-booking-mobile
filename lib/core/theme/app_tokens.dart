import 'package:flutter/material.dart';

/// Every colour, spacing and radius of the Dr-booking platform design lives in
/// this file. Screens read them from here or from the theme, never as raw hex.

/// The platform palette. The brand on top is always Dr-booking, never a clinic.
abstract final class AppColors {
  static const primary = Color(0xFF0F766E);
  static const primaryPressed = Color(0xFF115E59);
  static const primaryDark = primaryPressed;
  static const primaryContainer = Color(0xFFCCFBF1);
  static const primarySoft = primaryContainer;
  static const primaryTint = Color(0xFFF0FDFA);
  static const slotBorder = Color(0xFF99F6E4);
  static const onPrimary = Color(0xFFFFFFFF);

  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const line = border;
  static const inputBorder = Color(0xFFCBD5E1);
  static const softFill = Color(0xFFF1F5F9);
  static const placeholder = softFill;

  static const ink = Color(0xFF0F172A);
  static const inkSoft = Color(0xFF475569);
  static const muted = Color(0xFF64748B);
  static const disabled = Color(0xFF94A3B8);

  static const danger = Color(0xFFB91C1C);
  static const dangerLine = Color(0xFFFECACA);
  static const dangerSoft = Color(0xFFFEF2F2);
  static const dangerFill = Color(0xFFFEE2E2);

  static const warningBg = Color(0xFFFFFBEB);
  static const warningLine = Color(0xFFFDE68A);
  static const warningText = Color(0xFF78350F);
  static const warning = Color(0xFFB45309);
  static const warningSoft = warningBg;

  static const soonBg = Color(0xFFEDE9FE);
  static const soonText = Color(0xFF5B21B6);

  static const success = Color(0xFF166534);
  static const successSoft = Color(0xFFDCFCE7);
  static const successDot = Color(0xFF16A34A);
  static const whatsapp = successDot;
  static const star = Color(0xFFF59E0B);
}

/// A tinted label: text colour on its soft background, with a dot.
class AppTone {
  const AppTone(this.fg, this.bg, this.dot);
  final Color fg;
  final Color bg;
  final Color dot;
}

/// The six fixed status chips (background, text, dot).
abstract final class AppTones {
  static const pending = AppTone(
    Color(0xFF92400E),
    Color(0xFFFEF3C7),
    Color(0xFFD97706),
  );
  static const approved = AppTone(
    Color(0xFF166534),
    Color(0xFFDCFCE7),
    Color(0xFF16A34A),
  );
  static const rejected = AppTone(
    Color(0xFF991B1B),
    Color(0xFFFEE2E2),
    Color(0xFFDC2626),
  );
  static const cancelled = AppTone(
    Color(0xFF334155),
    Color(0xFFF1F5F9),
    Color(0xFF94A3B8),
  );
  static const completed = AppTone(
    Color(0xFF1E40AF),
    Color(0xFFDBEAFE),
    Color(0xFF2563EB),
  );
  static const noShow = AppTone(
    Color(0xFF1E293B),
    Color(0xFFE2E8F0),
    Color(0xFF475569),
  );

  // Aliases for the app's other states, mapped onto the six.
  static const confirmed = approved;
  static const checkedIn = approved;
  static const inProgress = completed;
  static const info = AppTone(
    Color(0xFF115E59),
    Color(0xFFCCFBF1),
    Color(0xFF0F766E),
  );
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;

  /// Side padding of every screen.
  static const screen = 20.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0; // inputs, secondary buttons, icon tiles
  static const button = 14.0; // primary CTA, day tile
  static const lg = 16.0; // cards
  static const xl = 20.0; // hero card
  static const pill = 999.0;
}

abstract final class AppSizes {
  static const clinicLogo = 40.0;
  static const clinicLogoLarge = 64.0;
  static const clinicCoverHeight = 180.0;
  static const doctorAvatar = 56.0;
  static const searchField = 52.0;
  static const button = 52.0;
  static const buttonSecondary = 44.0;
  static const chip = 44.0;
  static const slot = 44.0;
  static const dayTile = 78.0;
  static const iconTile = 40.0;
  static const minTouch = 44.0;
  static const navHeight = 84.0;
  static const iconStroke = 1.8;
  static const maxContentWidth = 760.0;
}

/// A booking limit shown to the patient. The backend stays the authority and
/// refuses a booking over either limit; these numbers only drive the counters.
abstract final class BookingLimits {
  static const perClinic = 3;
  static const total = 6;
}

/// The font family the app text uses (bundled, see pubspec).
const appFontFamily = 'Cairo';

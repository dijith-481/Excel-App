import 'package:flutter/material.dart';

/// Centralized design tokens for the **Excel 2026 Multiverse** design system.
///
/// All colors, spacing, corner radii, frosted-glass parameters, and motion
/// timings live here so they can be tuned globally in one place while
/// iterating on individual screens.
abstract final class ExcelColors {
  // Brand anchors
  static const Color brandMagenta = Color(0xFFC2185B);
  static const Color brandCoral = Color(0xFFE64A19);
  static const Color brandTeal = Color(0xFF006978);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);

  // Light palette (Porcelain / Frosted White)
  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFC81D5E),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFC2185B),
    onPrimaryContainer: Color(0xFFFFD9DF),
    secondary: Color(0xFFB02E00),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFC5929),
    onSecondaryContainer: Color(0xFF541100),
    tertiary: Color(0xFF005562),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF116F7E),
    onTertiaryContainer: Color(0xFFA6EFFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFFCF8FF),
    onSurface: Color(0xFF1C1B22),
    surfaceDim: Color(0xFFDDD8E3),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F2FC),
    surfaceContainer: Color(0xFFF1ECF6),
    surfaceContainerHigh: Color(0xFFEBE6F1),
    surfaceContainerHighest: Color(0xFFE5E1EB),
    onSurfaceVariant: Color(0xFF594045),
    outline: Color(0xFF8D6F75),
    outlineVariant: Color(0xFFE1BEC4),
    inverseSurface: Color(0xFF312F37),
    onInverseSurface: Color(0xFFF4EFF9),
    inversePrimary: Color(0xFFFFB1C2),
    surfaceTint: Color(0xFF9B0044),
  );

  // Dark palette (Deep Obsidian — never pure #000000)
  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE92C72),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFC81D5E),
    onPrimaryContainer: Color(0xFFFFE5EE),
    secondary: Color(0xFFFFB5A0),
    onSecondary: Color(0xFF601500),
    secondaryContainer: Color(0xFFCA3701),
    onSecondaryContainer: Color(0xFFFFECE7),
    tertiary: Color(0xFF85D2E3),
    onTertiary: Color(0xFF00363F),
    tertiaryContainer: Color(0xFF116F7E),
    onTertiaryContainer: Color(0xFFA6EFFF),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0A090F),
    onSurface: Color(0xFFE5E1EB),
    surfaceDim: Color(0xFF050508),
    surfaceBright: Color(0xFF2E2C36),
    surfaceContainerLowest: Color(0xFF050508),
    surfaceContainerLow: Color(0xFF121018),
    surfaceContainer: Color(0xFF16141E),
    surfaceContainerHigh: Color(0xFF1E1C26),
    surfaceContainerHighest: Color(0xFF262430),
    onSurfaceVariant: Color(0xFFE1BEC4),
    outline: Color(0xFFA8898E),
    outlineVariant: Color(0xFF594045),
    inverseSurface: Color(0xFFE5E1EB),
    onInverseSurface: Color(0xFF312F37),
    inversePrimary: Color(0xFFB90C55),
    surfaceTint: Color(0xFFFFB1C2),
  );
}

/// Spacing constants built on a 4px base unit.
abstract final class ExcelSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double section = 40;
  static const double pageMargin = 20;

  /// Bottom clearance for scroll views sitting behind the floating nav dock.
  static const double navClearance = 96;
}

/// Squircle-inspired corner radii. Nested elements step down:
/// `inner = outer - padding`.
abstract final class ExcelRadius {
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double full = 9999;

  static final BorderRadius smAll = BorderRadius.circular(sm);
  static final BorderRadius mdAll = BorderRadius.circular(md);
  static final BorderRadius lgAll = BorderRadius.circular(lg);
  static final BorderRadius xlAll = BorderRadius.circular(xl);
  static final BorderRadius xxlAll = BorderRadius.circular(xxl);
  static final BorderRadius pill = BorderRadius.circular(full);
}

/// Frosted & fluted glass parameters.
abstract final class ExcelGlass {
  /// Standard blur sigma for cards and navigation dock.
  static const double blurSigma = 10;

  /// Soft blur sigma for ambient background emblems behind frosted glass.
  static const double ambientBlurSigma = 22;

  /// Subtle theme color tint mixed into frosted white surfaces (1–5%).
  static const double lightTintMix = 0.035;

  /// Subtle theme color tint mixed into frosted obsidian surfaces in dark mode.
  static const double darkTintMix = 0.06;

  /// Opacity for the floating navigation dock.
  static const double navLightOpacity = 0.52;
  static const double navDarkOpacity = 0.46;

  /// Opacity for compact frosted cards.
  static const double cardLightOpacity = 0.86;
  static const double cardDarkOpacity = 0.74;

  /// Spacing between vertical fluted glass ribs (Onboarding screen).
  static const double fluteWidth = 8.0;
}

/// Motion durations and curves from the Multiverse design spec.
abstract final class ExcelMotion {
  static const Duration stateChange = Duration(milliseconds: 140);
  static const Duration surfaceEnter = Duration(milliseconds: 280);
  static const Duration surfaceExit = Duration(milliseconds: 180);
  static const Duration springMorph = Duration(milliseconds: 380);

  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeIn = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1.0);
}

/// Reusable 2026 logo asset paths.
abstract final class ExcelAssets {
  static const String logoLockup = 'assets/logos/excel_2026_lockup.png';
  static const String logoMark = 'assets/logos/excel_2026_mark.png';
  static const String logoWhite = 'assets/logos/excel_2026_white.png';
  static const String logoDarkMono = 'assets/logos/excel_2026_dark_mono.png';
  static const String logoEmblemHd = 'assets/logos/excel_2026_emblem_hd.png';
}

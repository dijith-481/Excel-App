import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Theme extension carrying frosted-glass & Multiverse surface parameters
/// across both light and dark modes.
@immutable
class ExcelSurfaceTokens extends ThemeExtension<ExcelSurfaceTokens> {
  final Color glassNavBackground;
  final Color glassNavBorder;
  final Color glassNavActivePill;
  final Color glassNavActiveContent;
  final Color glassNavInactiveContent;
  final Color glassCardBackground;
  final Color glassCardBorder;
  final Color onboardingBase;
  final Color flutedHighlight;
  final Color flutedShadow;
  final Color ambientShadow;
  final double watermarkOpacity;

  const ExcelSurfaceTokens({
    required this.glassNavBackground,
    required this.glassNavBorder,
    required this.glassNavActivePill,
    required this.glassNavActiveContent,
    required this.glassNavInactiveContent,
    required this.glassCardBackground,
    required this.glassCardBorder,
    required this.onboardingBase,
    required this.flutedHighlight,
    required this.flutedShadow,
    required this.ambientShadow,
    required this.watermarkOpacity,
  });

  /// Light mode: crisp frosted white with ~3.5% Multiverse magenta tint.
  factory ExcelSurfaceTokens.light() {
    final tintedWhite = Color.lerp(
      Colors.white,
      ExcelColors.brandMagenta,
      ExcelGlass.lightTintMix,
    )!;
    return ExcelSurfaceTokens(
      glassNavBackground: tintedWhite.withValues(alpha: ExcelGlass.navLightOpacity),
      glassNavBorder: ExcelColors.brandMagenta.withValues(alpha: 0.12),
      glassNavActivePill: ExcelColors.brandMagenta.withValues(alpha: 0.11),
      glassNavActiveContent: ExcelColors.lightScheme.primary,
      glassNavInactiveContent: const Color(0xFF4F3E43),
      glassCardBackground: tintedWhite.withValues(alpha: ExcelGlass.cardLightOpacity),
      glassCardBorder: Colors.white.withValues(alpha: 0.72),
      onboardingBase: ExcelColors.lightScheme.surface,
      flutedHighlight: Colors.white.withValues(alpha: 0.24),
      flutedShadow: ExcelColors.brandMagenta.withValues(alpha: 0.035),
      ambientShadow: ExcelColors.brandMagenta.withValues(alpha: 0.09),
      watermarkOpacity: 0.05,
    );
  }

  /// Dark mode: deep translucent obsidian with subtle Multiverse tint.
  factory ExcelSurfaceTokens.dark() {
    final tintedObsidian = Color.lerp(
      const Color(0xFF282334),
      ExcelColors.brandMagenta,
      0.08,
    )!;
    return ExcelSurfaceTokens(
      glassNavBackground: tintedObsidian.withValues(alpha: 0.54),
      glassNavBorder: Colors.white.withValues(alpha: 0.16),
      glassNavActivePill: ExcelColors.darkScheme.primary.withValues(alpha: 0.22),
      glassNavActiveContent: ExcelColors.darkScheme.primary,
      glassNavInactiveContent: ExcelColors.darkScheme.onSurfaceVariant,
      glassCardBackground: tintedObsidian.withValues(alpha: 0.62),
      glassCardBorder: Colors.white.withValues(alpha: 0.14),
      onboardingBase: ExcelColors.darkScheme.surface,
      flutedHighlight: Colors.white.withValues(alpha: 0.06),
      flutedShadow: Colors.black.withValues(alpha: 0.20),
      ambientShadow: Colors.black.withValues(alpha: 0.50),
      watermarkOpacity: 0.06,
    );
  }

  @override
  ExcelSurfaceTokens copyWith({
    Color? glassNavBackground,
    Color? glassNavBorder,
    Color? glassNavActivePill,
    Color? glassNavActiveContent,
    Color? glassNavInactiveContent,
    Color? glassCardBackground,
    Color? glassCardBorder,
    Color? onboardingBase,
    Color? flutedHighlight,
    Color? flutedShadow,
    Color? ambientShadow,
    double? watermarkOpacity,
  }) {
    return ExcelSurfaceTokens(
      glassNavBackground: glassNavBackground ?? this.glassNavBackground,
      glassNavBorder: glassNavBorder ?? this.glassNavBorder,
      glassNavActivePill: glassNavActivePill ?? this.glassNavActivePill,
      glassNavActiveContent: glassNavActiveContent ?? this.glassNavActiveContent,
      glassNavInactiveContent: glassNavInactiveContent ?? this.glassNavInactiveContent,
      glassCardBackground: glassCardBackground ?? this.glassCardBackground,
      glassCardBorder: glassCardBorder ?? this.glassCardBorder,
      onboardingBase: onboardingBase ?? this.onboardingBase,
      flutedHighlight: flutedHighlight ?? this.flutedHighlight,
      flutedShadow: flutedShadow ?? this.flutedShadow,
      ambientShadow: ambientShadow ?? this.ambientShadow,
      watermarkOpacity: watermarkOpacity ?? this.watermarkOpacity,
    );
  }

  @override
  ExcelSurfaceTokens lerp(ThemeExtension<ExcelSurfaceTokens>? other, double t) {
    if (other is! ExcelSurfaceTokens) return this;
    return ExcelSurfaceTokens(
      glassNavBackground: Color.lerp(glassNavBackground, other.glassNavBackground, t)!,
      glassNavBorder: Color.lerp(glassNavBorder, other.glassNavBorder, t)!,
      glassNavActivePill: Color.lerp(glassNavActivePill, other.glassNavActivePill, t)!,
      glassNavActiveContent: Color.lerp(glassNavActiveContent, other.glassNavActiveContent, t)!,
      glassNavInactiveContent: Color.lerp(glassNavInactiveContent, other.glassNavInactiveContent, t)!,
      glassCardBackground: Color.lerp(glassCardBackground, other.glassCardBackground, t)!,
      glassCardBorder: Color.lerp(glassCardBorder, other.glassCardBorder, t)!,
      onboardingBase: Color.lerp(onboardingBase, other.onboardingBase, t)!,
      flutedHighlight: Color.lerp(flutedHighlight, other.flutedHighlight, t)!,
      flutedShadow: Color.lerp(flutedShadow, other.flutedShadow, t)!,
      ambientShadow: Color.lerp(ambientShadow, other.ambientShadow, t)!,
      watermarkOpacity: lerpDouble(watermarkOpacity, other.watermarkOpacity, t),
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

/// Global light and dark [ThemeData] builders for Excel 2026 Multiverse.
abstract final class ExcelTheme {
  static ThemeData light() => _build(
    ExcelColors.lightScheme,
    ExcelSurfaceTokens.light(),
    SystemUiOverlayStyle.dark,
  );

  static ThemeData dark() => _build(
    ExcelColors.darkScheme,
    ExcelSurfaceTokens.dark(),
    SystemUiOverlayStyle.light,
  );

  static ThemeData _build(
    ColorScheme scheme,
    ExcelSurfaceTokens surfaces,
    SystemUiOverlayStyle overlayStyle,
  ) {
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: ExcelTypography.fontFamily,
      textTheme: ExcelTypography.buildTextTheme(scheme),
      extensions: [surfaces],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle,
        foregroundColor: scheme.onSurface,
        titleTextStyle: ExcelTypography.titleLg(color: scheme.onSurface),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: ExcelRadius.pill),
          padding: const EdgeInsets.symmetric(
            horizontal: ExcelSpacing.lg,
            vertical: 14,
          ),
          textStyle: ExcelTypography.labelLg(color: scheme.onPrimary),
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension ExcelThemeContext on BuildContext {
  ExcelSurfaceTokens get excelSurfaces =>
      Theme.of(this).extension<ExcelSurfaceTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? ExcelSurfaceTokens.dark()
          : ExcelSurfaceTokens.light());

  ColorScheme get excelColors => Theme.of(this).colorScheme;
}

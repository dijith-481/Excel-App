import 'package:flutter/material.dart';

/// Typography system powered exclusively by the bundled **Google Sans Flex**
/// variable font (`assets/fonts/GoogleSansFlex.ttf`), supporting live
/// interpolation of `wght`, `wdth`, `ROND`, `opsz`, and `slnt` axes.
abstract final class ExcelTypography {
  static const String fontFamily = 'GoogleSansFlex';

  static final Map<int, TextStyle> _styleCache = <int, TextStyle>{};
  static const int _maxCacheEntries = 256;

  /// Build a Google Sans Flex [TextStyle] with explicit variable-font axes.
  /// Quantizes optical size (`opsz`) to 2px buckets and caches styles so
  /// 120Hz scroll/sheet animations never thrash the glyph atlas.
  static TextStyle flex({
    required double fontSize,
    double wght = 400,
    double wdth = 100,
    double rond = 0,
    double? opsz,
    double slnt = 0,
    double? height,
    double? letterSpacing,
    Color? color,
    bool tabularNums = false,
  }) {
    final clampedWght = wght.clamp(1.0, 1000.0);
    final clampedWdth = wdth.clamp(25.0, 151.0);
    final clampedRond = rond.clamp(0.0, 100.0);
    // Bucket opsz to 2px increments so animated fontSize doesn't re-rasterize
    // a brand-new variable font atlas on every frame.
    final rawOpsz = (opsz ?? fontSize).clamp(6.0, 144.0);
    final bucketedOpsz = ((rawOpsz / 2.0).round() * 2.0).clamp(6.0, 144.0);
    final clampedSlnt = slnt.clamp(-10.0, 0.0);

    final cacheKey = Object.hash(
      (fontSize * 4).round(),
      clampedWght.round(),
      clampedWdth.round(),
      clampedRond.round(),
      bucketedOpsz.round(),
      (clampedSlnt * 10).round(),
      height == null ? null : (height * 100).round(),
      letterSpacing == null ? null : (letterSpacing * 100).round(),
      color?.toARGB32(),
      tabularNums,
    );

    final cached = _styleCache[cacheKey];
    if (cached != null) return cached;

    final style = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: _nearestWeight(clampedWght),
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      fontFeatures: tabularNums
          ? const [FontFeature.tabularFigures()]
          : null,
      fontVariations: [
        FontVariation('wght', clampedWght),
        FontVariation('wdth', clampedWdth),
        FontVariation('ROND', clampedRond),
        FontVariation('opsz', bucketedOpsz),
        FontVariation('slnt', clampedSlnt),
      ],
    );

    if (_styleCache.length >= _maxCacheEntries) {
      _styleCache.remove(_styleCache.keys.first);
    }
    _styleCache[cacheKey] = style;
    return style;
  }

  static FontWeight _nearestWeight(double wght) {
    if (wght < 150) return FontWeight.w100;
    if (wght < 250) return FontWeight.w200;
    if (wght < 350) return FontWeight.w300;
    if (wght < 450) return FontWeight.w400;
    if (wght < 550) return FontWeight.w500;
    if (wght < 650) return FontWeight.w600;
    if (wght < 750) return FontWeight.w700;
    if (wght < 850) return FontWeight.w800;
    return FontWeight.w900;
  }

  static TextStyle displayLg({Color? color}) => flex(
        fontSize: 32,
        wght: 800,
        wdth: 115,
        rond: 100,
        height: 36 / 32,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle headlineLg({Color? color}) => flex(
        fontSize: 26,
        wght: 700,
        wdth: 105,
        rond: 60,
        height: 32 / 26,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle headlineMd({Color? color}) => flex(
        fontSize: 22,
        wght: 700,
        wdth: 102,
        rond: 45,
        height: 28 / 22,
        letterSpacing: -0.1,
        color: color,
      );

  static TextStyle titleLg({Color? color}) => flex(
        fontSize: 18,
        wght: 600,
        wdth: 100,
        rond: 24,
        height: 24 / 18,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle titleMd({Color? color}) => flex(
        fontSize: 16,
        wght: 600,
        wdth: 100,
        rond: 20,
        height: 22 / 16,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle bodyMd({Color? color, bool tabularNums = false}) => flex(
        fontSize: 14,
        wght: 400,
        wdth: 100,
        height: 21 / 14,
        letterSpacing: 0.1,
        color: color,
        tabularNums: tabularNums,
      );

  static TextStyle bodySm({Color? color, bool tabularNums = false}) => flex(
        fontSize: 13,
        wght: 400,
        wdth: 100,
        height: 19 / 13,
        letterSpacing: 0.1,
        color: color,
        tabularNums: tabularNums,
      );

  static TextStyle labelLg({Color? color, bool tabularNums = false}) => flex(
        fontSize: 14,
        wght: 600,
        wdth: 100,
        rond: 40,
        height: 18 / 14,
        letterSpacing: 0.1,
        color: color,
        tabularNums: tabularNums,
      );

  static TextStyle labelMd({Color? color, bool tabularNums = false}) => flex(
        fontSize: 12,
        wght: 600,
        wdth: 100,
        rond: 35,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: color,
        tabularNums: tabularNums,
      );

  static TextStyle labelSm({Color? color, bool tabularNums = false}) => flex(
        fontSize: 11.5,
        wght: 600,
        wdth: 106,
        rond: 25,
        height: 14 / 11.5,
        letterSpacing: 0.5,
        color: color,
        tabularNums: tabularNums,
      );

  static TextTheme buildTextTheme(ColorScheme scheme) {
    final onSurface = scheme.onSurface;
    final onSurfaceVariant = scheme.onSurfaceVariant;
    return TextTheme(
      displayLarge: displayLg(color: onSurface),
      displayMedium: displayLg(color: onSurface).copyWith(fontSize: 28),
      displaySmall: headlineLg(color: onSurface),
      headlineLarge: headlineLg(color: onSurface),
      headlineMedium: headlineMd(color: onSurface),
      headlineSmall: titleLg(color: onSurface),
      titleLarge: titleLg(color: onSurface),
      titleMedium: titleMd(color: onSurface),
      titleSmall: labelLg(color: onSurface),
      bodyLarge: bodyMd(color: onSurface).copyWith(fontSize: 15),
      bodyMedium: bodyMd(color: onSurface),
      bodySmall: bodySm(color: onSurfaceVariant),
      labelLarge: labelLg(color: onSurface),
      labelMedium: labelMd(color: onSurfaceVariant),
      labelSmall: labelSm(color: onSurfaceVariant),
    );
  }
}

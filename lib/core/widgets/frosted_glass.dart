import 'dart:ui';

import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:flutter/material.dart';

/// Performance-tiered frosted container:
/// - `high` tier (when `allowLiveBlur: true`): capped `sigma <= 10` BackdropFilter.
/// - `balanced` / `lite` tiers: zero framebuffer readbacks; renders a crisp
///   tinted frosted surface with subtle specular edge highlight.
class FrostedGlassContainer extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final double blurSigma;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? boxShadow;
  final double? width;
  final double? height;
  final bool allowLiveBlur;

  const FrostedGlassContainer({
    super.key,
    required this.child,
    this.borderRadius,
    this.blurSigma = ExcelGlass.blurSigma,
    this.color,
    this.borderColor,
    this.borderWidth = 1.0,
    this.padding,
    this.boxShadow,
    this.width,
    this.height,
    this.allowLiveBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final perf = DevicePerfService.instance;
    return ValueListenableBuilder<PerfTier>(
      valueListenable: perf.tierNotifier,
      child: child,
      builder: (context, _, child) {
        final radius = borderRadius ?? ExcelRadius.xlAll;
        final useBlur = allowLiveBlur && perf.allowLiveBlur && blurSigma > 0.5;

        // Boost opacity when live blur is disabled so readability matches frosted glass
        // and allows GPU early-Z culling on lite devices.
        final baseColor = color ??
            (isDark ? const Color(0xFF22202A) : const Color(0xFFFDFBFF));
        final double targetAlpha = useBlur
            ? baseColor.a
            : (perf.isLite ? 1.0 : baseColor.a.clamp(0.90, 0.96));
        final fill = baseColor.withValues(alpha: targetAlpha);

        final stroke = borderColor ??
            (isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.82));

        final effectiveShadows =
            (perf.allowShadows && boxShadow != null && boxShadow!.isNotEmpty)
                ? boxShadow
                : null;

        if (!useBlur) {
          return Container(
            width: width,
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: borderWidth > 0
                  ? Border.all(color: stroke, width: borderWidth)
                  : null,
              boxShadow: effectiveShadows,
            ),
            child: child,
          );
        }

        final cappedSigma = blurSigma.clamp(0.0, 10.0);
        Widget content = ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: cappedSigma, sigmaY: cappedSigma),
            child: Container(
              width: width,
              height: height,
              padding: padding,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: radius,
                border: borderWidth > 0
                    ? Border.all(color: stroke, width: borderWidth)
                    : null,
              ),
              child: child,
            ),
          ),
        );

        if (effectiveShadows != null) {
          content = DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: effectiveShadows,
            ),
            child: content,
          );
        }

        return content;
      },
    );
  }
}

/// Single-shader fluted glass overlay (replaces per-rib loop shaders).
class FlutedGlassOverlay extends StatelessWidget {
  final double ribWidth;
  final Color highlightColor;
  final Color shadowColor;
  final bool crossHatch;

  const FlutedGlassOverlay({
    super.key,
    this.ribWidth = ExcelGlass.fluteWidth,
    required this.highlightColor,
    required this.shadowColor,
    this.crossHatch = true,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FlutedGlassPainter(
          ribWidth: ribWidth,
          highlightColor: highlightColor,
          shadowColor: shadowColor,
          crossHatch: crossHatch,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _FlutedGlassPainter extends CustomPainter {
  final double ribWidth;
  final Color highlightColor;
  final Color shadowColor;
  final bool crossHatch;

  _FlutedGlassPainter({
    required this.ribWidth,
    required this.highlightColor,
    required this.shadowColor,
    required this.crossHatch,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final step = ribWidth.clamp(4.0, 24.0);
    final rect = Offset.zero & size;

    // 1 single repeated gradient shader instead of (width / step) separate draw calls!
    final vPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        tileMode: TileMode.repeated,
        colors: [
          shadowColor,
          highlightColor,
          Colors.transparent,
          shadowColor,
        ],
        stops: const [0.0, 0.28, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, step, size.height));
    canvas.drawRect(rect, vPaint);

    if (crossHatch && !DevicePerfService.instance.isLite) {
      final hPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          tileMode: TileMode.repeated,
          colors: [
            highlightColor.withValues(alpha: highlightColor.a * 0.42),
            Colors.transparent,
            Colors.transparent,
          ],
          stops: const [0.0, 0.12, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, step));
      canvas.drawRect(rect, hPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FlutedGlassPainter oldDelegate) {
    return oldDelegate.ribWidth != ribWidth ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.crossHatch != crossHatch;
  }
}

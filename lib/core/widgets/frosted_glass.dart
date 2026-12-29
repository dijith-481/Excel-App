import 'dart:ui';

import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:flutter/material.dart';

/// Hard frosted-glass container using [BackdropFilter] with a subtle
/// theme-tinted surface fill and hairline border.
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
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? ExcelRadius.xlAll;
    final fill = color ??
        (isDark
            ? const Color(0xFF201F26).withValues(alpha: 0.84)
            : Colors.white.withValues(alpha: 0.85));
    final stroke = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.6));

    Widget content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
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

    if (boxShadow != null && boxShadow!.isNotEmpty) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow,
        ),
        child: content,
      );
    }

    return content;
  }
}

/// Subtle micro-grid fluted glass overlay used on the Onboarding canvas to
/// refract the ambient Multiverse plasma and drifting Excel 2026 emblems.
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
    // Vertical frosted ribs
    for (double x = 0; x < size.width; x += step) {
      final rect = Rect.fromLTWH(x, 0, step, size.height);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            shadowColor,
            highlightColor,
            Colors.transparent,
            shadowColor,
          ],
          stops: const [0.0, 0.28, 0.65, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }

    // Subtle horizontal micro-grid for the woven lens effect
    if (crossHatch) {
      final hPaint = Paint()
        ..color = highlightColor.withValues(alpha: highlightColor.a * 0.42)
        ..strokeWidth = 0.8;
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), hPaint);
      }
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

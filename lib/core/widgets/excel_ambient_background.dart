import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:flutter/material.dart';

/// Shared Multiverse ambient background used across app screens.
/// Uses the already-blurred Multiverse plasma wash, soft radial corner orbs,
/// and a faint centered Excel 2026 emblem watermark — zero per-frame
/// BackdropFilter overhead so route transitions stay 60fps and hang-free.
class ExcelAmbientBackground extends StatelessWidget {
  final Widget child;
  final bool showWatermark;

  const ExcelAmbientBackground({
    super.key,
    required this.child,
    this.showWatermark = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Isolate the static plasma background + orbs + watermark on its own
        // cached GPU layer so tab swipes and list scrolls never repaint it!
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.surface),

              // Already-softly-blurred Multiverse plasma background
              Opacity(
                opacity: isDark ? 0.44 : 0.58,
                child: Image.asset(
                  isDark
                      ? 'assets/images/multiverse_bg_dark.jpg'
                      : 'assets/images/multiverse_bg_light.jpg',
                  fit: BoxFit.cover,
                  cacheWidth: 1080,
                  gaplessPlayback: true,
                ),
              ),

              // Soft zero-allocation corner Multiverse blooms
              IgnorePointer(
                child: CustomPaint(
                  painter: _AmbientOrbsPainter(isDark: isDark),
                ),
              ),

              // Whisper-subtle centered Excel 2026 emblem watermark
              if (showWatermark)
                IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: surfaces.watermarkOpacity * 0.42,
                      child: const _WatermarkMark(size: 320),
                    ),
                  ),
                ),

              // Lighter translucent surface veil so frosted cards pop clearly against rich blooms
              ColoredBox(
                color: scheme.surface.withValues(alpha: isDark ? 0.36 : 0.32),
              ),
            ],
          ),
        ),

        child,
      ],
    );
  }
}

class _AmbientOrbsPainter extends CustomPainter {
  final bool isDark;

  _AmbientOrbsPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset c, double r, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.36),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    blob(
      Offset(size.width * 0.14, size.height * 0.12),
      250,
      ExcelColors.brandMagenta,
      isDark ? 0.34 : 0.28,
    );
    blob(
      Offset(size.width * 0.88, size.height * 0.26),
      235,
      const Color(0xFFFC5929),
      isDark ? 0.30 : 0.24,
    );
    blob(
      Offset(size.width * 0.78, size.height * 0.60),
      215,
      const Color(0xFF7C3AED),
      isDark ? 0.24 : 0.18,
    );
    blob(
      Offset(size.width * 0.20, size.height * 0.86),
      235,
      ExcelColors.brandTeal,
      isDark ? 0.28 : 0.23,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientOrbsPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}

class _WatermarkMark extends StatelessWidget {
  final double size;

  const _WatermarkMark({required this.size});

  @override
  Widget build(BuildContext context) {
    const double sourceWidth = 479;
    const double sourceHeight = 521;
    const double cropTopFraction = 72 / sourceHeight;
    const double cropHeightFraction = (376 - 72) / sourceHeight;

    final double fullImageHeight = size / cropHeightFraction;
    final double fullImageWidth = fullImageHeight * (sourceWidth / sourceHeight);

    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: fullImageWidth,
          maxWidth: fullImageWidth,
          minHeight: fullImageHeight,
          maxHeight: fullImageHeight,
          child: Transform.translate(
            offset: Offset(0, -fullImageHeight * cropTopFraction),
            child: Image.asset(
              ExcelAssets.logoLockup,
              fit: BoxFit.contain,
              cacheWidth: 640,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
  }
}

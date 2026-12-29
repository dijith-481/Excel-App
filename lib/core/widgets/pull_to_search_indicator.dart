import 'dart:math' as math;

import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// Shared two-stage pull detent thresholds used by Explore / Schedule / You.
abstract final class PullToSearchMetrics {
  /// Overscroll (in logical px) that arms the search detent.
  static const double searchThresholdPx = 56.0;

  /// Extra overscroll beyond the search detent that arms the refresh detent.
  static const double refreshExtraPx = 92.0;

  static const double searchArm = 1.0;
  static const double searchDisarm = 0.72;
  static const double refreshStageStart = 1.25;
  static const double refreshArm = 2.0;
  static const double refreshDisarm = 1.72;

  /// Maps negative scroll overscroll (`-pixels`) to a 0..2 detent progress:
  /// `0..1` = search (0..56px), `1..2` = refresh (56..148px).
  static double progressForOverscroll(double pixels) {
    final over = -pixels;
    if (over <= 0) return 0.0;
    if (over <= searchThresholdPx) {
      return (over / searchThresholdPx).clamp(0.0, 1.0);
    }
    return 1.0 +
        ((over - searchThresholdPx) / refreshExtraPx).clamp(0.0, 1.0);
  }
}

/// Distinguishes a deliberate slow, long pull from a fast overscroll bounce so
/// only a slow sustained drag arms the refresh detent.
class PullToSearchGesture {
  static const double maxSlowVelocityPxPerMs = 1.4;

  DateTime? _lastAt;
  double _lastOver = 0.0;
  double _slowTravel = 0.0;

  /// Feed the current overscroll (`-pixels`) on each drag update.
  /// Returns true once the user has pulled slowly past the refresh threshold.
  bool shouldArmRefresh(double overscroll) {
    final now = DateTime.now();
    final dt = _lastAt == null
        ? 16.0
        : (now.difference(_lastAt!).inMilliseconds).clamp(8, 80).toDouble();
    final dy = overscroll - _lastOver;
    _lastAt = now;
    _lastOver = overscroll;

    if (dy > 0) {
      if (dy / dt <= maxSlowVelocityPxPerMs) {
        _slowTravel += dy;
      } else {
        _slowTravel = 0.0;
      }
    } else if (dy < -2) {
      _slowTravel = 0.0;
    }

    return _slowTravel >= PullToSearchMetrics.refreshExtraPx &&
        overscroll >=
            PullToSearchMetrics.searchThresholdPx +
                PullToSearchMetrics.refreshExtraPx;
  }

  void reset() {
    _lastAt = null;
    _lastOver = 0.0;
    _slowTravel = 0.0;
  }
}

/// Sleek iOS/Spotlight-style pull-down search detent that smoothly escalates
/// into a **Pull further to refresh** detent, and holds an animated Excel 2026
/// monochrome logo loader while the list refreshes.
/// Driven by a `ValueNotifier<double>` (0.0 -> 2.0) so it animates at 120fps
/// with zero full-screen rebuilds.
class PullToSearchIndicator extends StatelessWidget {
  final ValueNotifier<double> progress;
  final double topOffset;
  final bool isSearchActive;
  final bool isRefreshing;

  const PullToSearchIndicator({
    super.key,
    required this.progress,
    required this.topOffset,
    this.isSearchActive = false,
    this.isRefreshing = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      top: topOffset,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (context, p, _) {
            if (p <= 0.02 && !isRefreshing) return const SizedBox.shrink();

            final clamped = p.clamp(0.0, 2.0);
            final searchT = clamped.clamp(0.0, 1.0);
            final refreshT = ((clamped - PullToSearchMetrics.refreshStageStart) /
                    (PullToSearchMetrics.refreshArm -
                        PullToSearchMetrics.refreshStageStart))
                .clamp(0.0, 1.0);
            final refreshArmed = clamped >= PullToSearchMetrics.refreshArm;
            final searchArmed = clamped >= PullToSearchMetrics.searchArm &&
                clamped < PullToSearchMetrics.refreshStageStart;
            final accentActive = isRefreshing || refreshArmed || searchArmed;

            final dy = isRefreshing
                ? 26.0
                : (searchT * 28.0 - 18.0) + refreshT * 24.0;
            final scale = isRefreshing
                ? 1.0
                : refreshArmed
                    ? 1.08
                    : (0.72 + 0.28 * searchT + refreshT * 0.04);
            final opacity = isRefreshing
                ? 1.0
                : (searchT + refreshT * 0.15).clamp(0.0, 1.0);

            final mode = isRefreshing
                ? 'refreshing'
                : (refreshT > 0.02 ? 'refresh' : 'search');

            return Center(
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: ExcelMotion.easeOut,
                      padding: EdgeInsets.symmetric(
                        horizontal: isRefreshing || refreshT > 0.02 ? 16 : 12,
                        vertical: isRefreshing ? 9 : 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: ExcelRadius.pill,
                        color: accentActive
                            ? scheme.primary
                            : (isDark
                                ? const Color(0xFF2A2931).withValues(alpha: 0.94)
                                : Colors.white.withValues(alpha: 0.94)),
                        border: Border.all(
                          color: accentActive
                              ? Colors.white.withValues(alpha: 0.24)
                              : (isDark ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.10),
                          width: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentActive
                                ? scheme.primary.withValues(alpha: 0.36)
                                : Colors.black.withValues(alpha: 0.12),
                            blurRadius: accentActive ? 20 : 12,
                            offset: const Offset(0, 6),
                            spreadRadius: -3,
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        switchInCurve: ExcelMotion.easeOut,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.9, end: 1.0)
                                .animate(anim),
                            child: child,
                          ),
                        ),
                        child: mode == 'refreshing'
                            ? _buildRefreshingContent()
                            : (mode == 'refresh'
                                ? _buildRefreshPullContent(
                                    scheme,
                                    refreshT: refreshT,
                                    armed: refreshArmed,
                                  )
                                : _buildSearchContent(
                                    scheme,
                                    searchT: searchT,
                                    armed: searchArmed,
                                  )),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchContent(
    ColorScheme scheme, {
    required double searchT,
    required bool armed,
  }) {
    return Row(
      key: const ValueKey('pull-mode-search'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: (1.0 - searchT) * -0.5,
          child: HugeIcon(
            icon: isSearchActive
                ? HugeIcons.strokeRoundedCancel01
                : HugeIcons.strokeRoundedSearch01,
            size: 16,
            color: armed ? Colors.white : scheme.primary,
            strokeWidth: armed ? 2.5 : 2.1,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          isSearchActive
              ? (armed ? 'Release to hide' : 'Pull to hide')
              : (armed ? 'Release to search' : 'Pull to search'),
          style: ExcelTypography.labelSm(
            color: armed ? Colors.white : scheme.onSurface,
          ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildRefreshPullContent(
    ColorScheme scheme, {
    required double refreshT,
    required bool armed,
  }) {
    return Row(
      key: const ValueKey('pull-mode-refresh'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: refreshT * 0.5,
          child: ExcelMonochromeLoader(
            size: 26,
            color: armed ? Colors.white : scheme.primary,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          armed ? 'Release to refresh' : 'Pull to refresh',
          style: ExcelTypography.labelSm(
            color: armed ? Colors.white : scheme.onSurface,
          ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildRefreshingContent() {
    return Row(
      key: const ValueKey('pull-mode-refreshing'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _ExcelRefreshOrb(size: 32, color: Colors.white),
        const SizedBox(width: 10),
        Text(
          'Refreshing…',
          style: ExcelTypography.labelSm(color: Colors.white).copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Orbiting Excel 2026 monochrome logo spinner shown only while refreshing.
class _ExcelRefreshOrb extends StatefulWidget {
  final double size;
  final Color color;

  const _ExcelRefreshOrb({required this.size, required this.color});

  @override
  State<_ExcelRefreshOrb> createState() => _ExcelRefreshOrbState();
}

class _ExcelRefreshOrbState extends State<_ExcelRefreshOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Transform.rotate(
                angle: _spin.value * 2 * math.pi,
                child: CustomPaint(
                  painter: _OrbitArcPainter(
                    color: widget.color.withValues(alpha: 0.92),
                  ),
                ),
              ),
              Center(
                child: ExcelMonochromeLoader(
                  size: widget.size * 0.62,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrbitArcPainter extends CustomPainter {
  final Color color;

  const _OrbitArcPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = color;
    // A single almost-half-circle sweep (~158°) around the Excel logo.
    canvas.drawArc(rect, -0.7, math.pi * 0.88, false, paint);
  }

  @override
  bool shouldRepaint(covariant _OrbitArcPainter oldDelegate) =>
      oldDelegate.color != color;
}

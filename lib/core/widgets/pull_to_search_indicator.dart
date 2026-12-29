import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// Sleek iOS/Spotlight-style pull-down search detent indicator.
/// Driven by a `ValueNotifier<double>` (0.0 -> 1.0) so it animates at 60fps
/// with zero full-screen rebuilds.
class PullToSearchIndicator extends StatelessWidget {
  final ValueNotifier<double> progress;
  final double topOffset;
  final bool isSearchActive;

  const PullToSearchIndicator({
    super.key,
    required this.progress,
    required this.topOffset,
    this.isSearchActive = false,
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
            if (p <= 0.02) return const SizedBox.shrink();
            final armed = p >= 1.0;
            final clamped = p.clamp(0.0, 1.0);
            final dy = (clamped * 28.0) - 18.0;
            final scale = armed ? 1.08 : (0.72 + 0.28 * clamped);

            return Center(
              child: Transform.translate(
                offset: Offset(0, dy),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutBack,
                  scale: scale,
                  child: Opacity(
                    opacity: clamped,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: ExcelMotion.easeOut,
                      padding: EdgeInsets.symmetric(
                        horizontal: armed ? 16 : 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: ExcelRadius.pill,
                        color: armed
                            ? scheme.primary
                            : (isDark
                                ? const Color(0xFF2A2931).withValues(alpha: 0.94)
                                : Colors.white.withValues(alpha: 0.94)),
                        border: Border.all(
                          color: armed
                              ? Colors.white.withValues(alpha: 0.24)
                              : (isDark ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.10),
                          width: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: armed
                                ? scheme.primary.withValues(alpha: 0.36)
                                : Colors.black.withValues(alpha: 0.12),
                            blurRadius: armed ? 18 : 12,
                            offset: const Offset(0, 6),
                            spreadRadius: -3,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.rotate(
                            angle: (1.0 - clamped) * -0.5,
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
                                : (armed
                                    ? 'Release to search'
                                    : 'Pull to search'),
                            style: ExcelTypography.labelSm(
                              color: armed ? Colors.white : scheme.onSurface,
                            ).copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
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
}

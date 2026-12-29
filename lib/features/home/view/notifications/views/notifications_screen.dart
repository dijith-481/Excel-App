import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// 2-step expandable frosted-glass Notifications bottom sheet
/// (snaps cleanly between half-height `0.50` and expanded `0.90`).
Widget notificationsModal(BuildContext context) {
  final scheme = context.excelColors;
  final surfaces = context.excelSurfaces;
  final bottomPad = MediaQuery.paddingOf(context).bottom;

  return DraggableScrollableSheet(
    initialChildSize: 0.50,
    minChildSize: 0.34,
    maxChildSize: 0.90,
    snap: true,
    snapSizes: const [0.50, 0.90],
    expand: false,
    builder: (context, scrollController) {
      return FrostedGlassContainer(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        blurSigma: 40,
        color: scheme.surface.withValues(alpha: 0.48),
        borderWidth: 1.0,
        borderColor: surfaces.glassCardBorder,
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          12,
          ExcelSpacing.pageMargin,
          bottomPad + ExcelSpacing.lg,
        ),
        child: CustomScrollView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.30),
                        borderRadius: ExcelRadius.pill,
                      ),
                    ),
                  ),
                  const SizedBox(height: ExcelSpacing.lg),
                  Text(
                    'Notifications',
                    style: ExcelTypography.flex(
                      fontSize: 28,
                      wght: 860,
                      wdth: 108,
                      rond: 85,
                      slnt: -3,
                      letterSpacing: -0.9,
                      height: 1.05,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Swipe up to expand your updates',
                    style: ExcelTypography.bodySm(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_rounded,
                      color: scheme.primary,
                      size: 56,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'ALL CAUGHT UP',
                      textAlign: TextAlign.center,
                      style: ExcelTypography.flex(
                        fontSize: 28,
                        wght: 920,
                        wdth: 118,
                        rond: 100,
                        slnt: -6,
                        letterSpacing: -1.0,
                        height: 1.0,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No new updates yet.\nRegistered event alerts will land right here.',
                      textAlign: TextAlign.center,
                      style: ExcelTypography.bodyMd(
                        color: scheme.onSurfaceVariant,
                      ).copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: ExcelAmbientBackground(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                ExcelSpacing.pageMargin,
                topPad + 12,
                ExcelSpacing.pageMargin,
                ExcelSpacing.md,
              ),
              child: Row(
                children: [
                  Material(
                    color: surfaces.glassNavBackground,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowLeft01,
                            color: scheme.onSurface,
                            size: 20,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Notifications',
                    style: ExcelTypography.flex(
                      fontSize: 24,
                      wght: 860,
                      wdth: 108,
                      rond: 85,
                      slnt: -3,
                      letterSpacing: -0.7,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ExcelSpacing.pageMargin,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_rounded,
                        color: scheme.primary,
                        size: 62,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'ALL CAUGHT UP',
                        textAlign: TextAlign.center,
                        style: ExcelTypography.flex(
                          fontSize: 30,
                          wght: 920,
                          wdth: 118,
                          rond: 100,
                          slnt: -6,
                          letterSpacing: -1.0,
                          height: 1.0,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No new updates yet.\nRegistered event alerts will land right here.',
                        textAlign: TextAlign.center,
                        style: ExcelTypography.bodyMd(
                          color: scheme.onSurfaceVariant,
                        ).copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:flutter/material.dart';

class DialogueSheet extends StatelessWidget {
  const DialogueSheet({
    super.key,
    required this.title,
    required this.description,
    required this.primaryActionText,
    required this.secondaryActionText,
    required this.onPrimaryAction,
    required this.onSecondaryAction,
  });

  final String title;
  final String description;
  final String primaryActionText;
  final String secondaryActionText;
  final VoidCallback onPrimaryAction;
  final VoidCallback onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        ExcelSpacing.pageMargin,
        0,
        ExcelSpacing.pageMargin,
        bottomPad + ExcelSpacing.md,
      ),
      child: FrostedGlassContainer(
        borderRadius: BorderRadius.circular(32),
        blurSigma: 40,
        color: scheme.surface.withValues(alpha: 0.72),
        borderWidth: 1.0,
        borderColor: surfaces.glassCardBorder,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.30),
                  borderRadius: ExcelRadius.pill,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: ExcelTypography.flex(
                fontSize: 26,
                wght: 880,
                wdth: 112,
                rond: 90,
                slnt: -4,
                letterSpacing: -0.6,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: ExcelTypography.bodyMd(
                color: scheme.onSurfaceVariant,
              ).copyWith(height: 1.48),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: scheme.onSurface.withValues(alpha: 0.08),
                    borderRadius: ExcelRadius.pill,
                    child: InkWell(
                      borderRadius: ExcelRadius.pill,
                      onTap: onSecondaryAction,
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: Text(
                            secondaryActionText,
                            style: ExcelTypography.labelLg(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: scheme.primary,
                    borderRadius: ExcelRadius.pill,
                    child: InkWell(
                      borderRadius: ExcelRadius.pill,
                      onTap: onPrimaryAction,
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: Text(
                            primaryActionText,
                            style: ExcelTypography.labelLg(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

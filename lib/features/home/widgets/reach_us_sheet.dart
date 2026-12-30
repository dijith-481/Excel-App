import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

final Uri _url = Uri.parse(
  'geo:10.0283637,76.3263237?q=Government Model Engineering College',
);

Widget reachUsModal(BuildContext context) {
  final scheme = context.excelColors;
  final surfaces = context.excelSurfaces;
  final bottomPad = MediaQuery.paddingOf(context).bottom;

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
    child: Column(
      mainAxisSize: MainAxisSize.min,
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
          'Reach Us',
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
          'Govt. Model Engineering College, Kochi',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ExcelTypography.bodySm(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ExcelSpacing.lg),
        Container(
          decoration: BoxDecoration(
            borderRadius: ExcelRadius.xlAll,
            boxShadow: DevicePerfService.instance.allowShadows
                ? [
                    BoxShadow(
                      color: surfaces.ambientShadow,
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: ExcelRadius.xlAll,
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.asset(
                    'assets/images/MapsicleMap.png',
                    fit: BoxFit.cover,
                    cacheWidth: 720,
                    filterQuality: FilterQuality.low,
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: FrostedGlassContainer(
                    borderRadius: ExcelRadius.pill,
                    blurSigma: 24,
                    color: scheme.surface.withValues(alpha: 0.82),
                    borderWidth: 0.8,
                    borderColor: Colors.white.withValues(alpha: 0.75),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          color: scheme.primary,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Thrikkakara, Ernakulam',
                          style: ExcelTypography.labelSm(
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ExcelSpacing.lg),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _launchUrl,
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'View on Google Maps',
                  style: ExcelTypography.labelLg(color: Colors.white),
                ),
                const SizedBox(width: 8),
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight02,
                  color: Colors.white,
                  size: 18,
                  strokeWidth: 2,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Future<void> _launchUrl() async {
  if (!await launchUrl(_url)) {
    throw 'Could not launch $_url';
  }
}

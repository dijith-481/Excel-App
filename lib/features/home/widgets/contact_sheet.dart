import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

const String _twitterBirdSvg = '''
<svg viewBox="0 0 24 24" fill="currentColor" xmlns="http://www.w3.org/2000/svg">
  <path d="M23 3a10.9 10.9 0 0 1-3.14 1.53 4.48 4.48 0 0 0-7.86 3v1A10.66 10.66 0 0 1 3 4s-4 9 5 13a11.64 11.64 0 0 1-7 2c9 5 20 0 20-11.5a4.5 4.5 0 0 0-.08-.83A7.72 7.72 0 0 0 23 3z"/>
</svg>
''';

Widget contactUsModal(BuildContext context) {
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
          'Stay In Touch',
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
          'Reach the Excel 2026 team anytime',
          style: ExcelTypography.bodySm(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ExcelSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _FrostedActionTile(
                label: 'Call Us',
                primary: true,
                leading: const HugeIcon(
                  icon: HugeIcons.strokeRoundedCall,
                  color: Colors.white,
                  size: 18,
                  strokeWidth: 2,
                ),
                onTap: () => launchUrl(Uri.parse('tel:+919961343102')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FrostedActionTile(
                label: 'Website',
                leading: HugeIcon(
                  icon: HugeIcons.strokeRoundedGlobe02,
                  color: scheme.onSurface,
                  size: 18,
                  strokeWidth: 2,
                ),
                onTap: () => launchUrl(Uri.parse('https://excelmec.org')),
              ),
            ),
          ],
        ),
        const SizedBox(height: ExcelSpacing.lg),
        Text(
          'Our Socials',
          style: ExcelTypography.flex(
            fontSize: 16,
            wght: 740,
            wdth: 104,
            rond: 60,
            letterSpacing: -0.2,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: ExcelSpacing.sm + 4),
        Row(
          children: [
            Expanded(
              child: _FrostedActionTile(
                label: 'Instagram',
                leading: Image.asset(
                  'assets/icons/insta.png',
                  width: 22,
                  height: 22,
                  color: scheme.onSurface,
                  colorBlendMode: BlendMode.srcIn,
                ),
                onTap: () =>
                    launchUrl(Uri.parse('https://www.instagram.com/excelmec/')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FrostedActionTile(
                label: 'Facebook',
                leading: Image.asset(
                  'assets/icons/facebook.png',
                  width: 22,
                  height: 22,
                  color: scheme.onSurface,
                  colorBlendMode: BlendMode.srcIn,
                ),
                onTap: () =>
                    launchUrl(Uri.parse('https://www.facebook.com/excelmec/')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FrostedActionTile(
                label: 'LinkedIn',
                leading: Image.asset(
                  'assets/icons/linkedin.png',
                  width: 22,
                  height: 22,
                  color: scheme.onSurface,
                  colorBlendMode: BlendMode.srcIn,
                ),
                onTap: () => launchUrl(
                  Uri.parse('https://www.linkedin.com/company/excelmec/'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FrostedActionTile(
                label: 'Twitter',
                leading: SvgPicture.string(
                  _twitterBirdSvg,
                  width: 19,
                  height: 19,
                  colorFilter: ColorFilter.mode(
                    scheme.onSurface,
                    BlendMode.srcIn,
                  ),
                ),
                onTap: () =>
                    launchUrl(Uri.parse('https://twitter.com/excelmec/')),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _FrostedActionTile extends StatelessWidget {
  final String label;
  final Widget leading;
  final bool primary;
  final VoidCallback onTap;

  const _FrostedActionTile({
    required this.label,
    required this.leading,
    this.primary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Material(
      color: primary
          ? scheme.primary
          : scheme.surface.withValues(alpha: 0.72),
      borderRadius: ExcelRadius.pill,
      child: InkWell(
        onTap: onTap,
        borderRadius: ExcelRadius.pill,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                leading,
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ExcelTypography.labelLg(
                      color: primary ? Colors.white : scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

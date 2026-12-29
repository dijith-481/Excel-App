import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ProfileSignInScreen extends StatefulWidget {
  const ProfileSignInScreen({super.key});

  @override
  State<ProfileSignInScreen> createState() => _ProfileSignInScreenState();
}

class _ProfileSignInScreenState extends State<ProfileSignInScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _showDebugJwtDialog(BuildContext context) async {
    final jwtController = TextEditingController();
    final refreshController = TextEditingController();
    final bloc = context.read<ProfileBloc>();

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Use real Excel JWT'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: jwtController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'accessToken (JWT)',
                hintText: 'eyJhbGciOi...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: refreshController,
              decoration: const InputDecoration(
                labelText: 'refreshToken (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final jwt = jwtController.text.trim();
              if (jwt.isEmpty) return;
              Navigator.of(dialogCtx).pop();
              bloc.add(
                DebugTokenLoginEvent(
                  jwt: jwt,
                  refreshToken: refreshController.text.trim(),
                ),
              );
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      jwtController.dispose();
      refreshController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          24,
          ExcelSpacing.pageMargin,
          bottomPad + 104,
        ),
        child: AnimatedBuilder(
          animation: _entrance,
          builder: (context, _) {
            double stage(double start, double span) =>
                const Cubic(0.22, 1.0, 0.36, 1.0).transform(
                  ((_entrance.value - start) / span).clamp(0.0, 1.0),
                );
            final pLogo = stage(0.0, 0.55);
            final pTitle = stage(0.14, 0.62);
            final pCopy = stage(0.28, 0.58);
            final pBtn = stage(0.38, 0.62);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 2),

                // Crisp unclipped Excel 2026 emblem
                Opacity(
                  opacity: pLogo,
                  child: Transform.scale(
                    scale: 0.86 + 0.14 * pLogo,
                    alignment: Alignment.centerLeft,
                    child: const _SignInExcelMark(size: 74),
                  ),
                ),

                const SizedBox(height: 22),

                // Huge, funky, slanted variable-font headline with curved underline!
                Opacity(
                  opacity: pTitle,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - pTitle) * 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'SIGN IN',
                          style: ExcelTypography.flex(
                            fontSize: 56,
                            wght: 960,
                            wdth: 122,
                            rond: 100,
                            slnt: -10,
                            letterSpacing: -2.2,
                            height: 0.90,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'WITH GOOGLE',
                          style: ExcelTypography.flex(
                            fontSize: 40,
                            wght: 900,
                            wdth: 112,
                            rond: 100,
                            slnt: -9,
                            letterSpacing: -1.4,
                            height: 0.96,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        CustomPaint(
                          size: const Size(248, 16),
                          painter: _CurvedSwipeUnderlinePainter(
                            color: scheme.primary,
                            progress: pTitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Opacity(
                  opacity: pCopy,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - pCopy) * 16),
                    child: Text(
                      'Keep your registrations, event pass, and Excel 2026 schedule synced across every device.',
                      style: ExcelTypography.bodyMd(
                        color: scheme.onSurfaceVariant,
                      ).copyWith(fontSize: 16.5, height: 1.48),
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // Chunky full-width Google Sign-In pill CTA
                Opacity(
                  opacity: pBtn,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - pBtn) * 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _GoogleSignInPillButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            context
                                .read<ProfileBloc>()
                                .add(LoginProfileRoutine());
                          },
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _showDebugJwtDialog(context);
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: scheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(Icons.key_rounded, size: 16),
                                label: Text(
                                  'Use real JWT (debug)',
                                  style: ExcelTypography.labelSm(
                                    color: scheme.primary,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  context
                                      .read<ProfileBloc>()
                                      .add(DebugPreviewLoginEvent());
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: scheme.onSurfaceVariant,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(
                                  Icons.visibility_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Preview UI',
                                  style: ExcelTypography.labelSm(
                                    color: scheme.onSurfaceVariant,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GoogleSignInPillButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _GoogleSignInPillButton({required this.onPressed});

  static const String _googleGSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
  <path fill="#4285F4" d="M23.49 12.27c0-.79-.07-1.54-.2-2.27H12v4.51h6.47c-.29 1.48-1.14 2.73-2.4 3.58v3h3.86c2.26-2.09 3.56-5.17 3.56-8.82z"/>
  <path fill="#34A853" d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.86-3c-1.08.72-2.45 1.16-4.07 1.16-3.13 0-5.78-2.11-6.73-4.96H1.29v3.09C3.26 21.3 7.31 24 12 24z"/>
  <path fill="#FBBC05" d="M5.27 14.29c-.25-.72-.38-1.49-.38-2.29s.14-1.57.38-2.29V6.62H1.29C.47 8.24 0 10.06 0 12s.47 3.76 1.29 5.38l3.98-3.09z"/>
  <path fill="#EA4335" d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42C17.95 1.19 15.24 0 12 0 7.31 0 3.26 2.7 1.29 6.62l3.98 3.09c.95-2.85 3.6-4.96 6.73-4.96z"/>
</svg>
''';

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Container(
      decoration: BoxDecoration(
        borderRadius: ExcelRadius.pill,
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Material(
        color: scheme.primary,
        borderRadius: ExcelRadius.pill,
        child: InkWell(
          borderRadius: ExcelRadius.pill,
          onTap: onPressed,
          child: SizedBox(
            height: 62,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 22, 0),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Center(
                      child: SvgPicture.string(
                        _googleGSvg,
                        width: 22,
                        height: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Continue with Google',
                      style: ExcelTypography.flex(
                        fontSize: 18,
                        wght: 860,
                        wdth: 108,
                        rond: 95,
                        slnt: -3,
                        letterSpacing: -0.4,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurvedSwipeUnderlinePainter extends CustomPainter {
  final Color color;
  final double progress;

  const _CurvedSwipeUnderlinePainter({
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.88)
      ..strokeWidth = 5.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(2, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.44,
        size.height * -0.10,
        size.width,
        size.height * 0.48,
      );

    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      final extract = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedSwipeUnderlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}

class _SignInExcelMark extends StatelessWidget {
  final double size;

  const _SignInExcelMark({required this.size});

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
            ),
          ),
        ),
      ),
    );
  }
}

/// Kept for compatibility with `profile_main.dart`.
class ProfileGradientButton extends StatelessWidget {
  const ProfileGradientButton({
    super.key,
    required this.icon,
    required this.title,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Material(
      color: scheme.primary,
      borderRadius: ExcelRadius.pill,
      child: InkWell(
        borderRadius: ExcelRadius.pill,
        onTap: onPressed,
        child: SizedBox(
          width: 221,
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: ExcelTypography.labelLg(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

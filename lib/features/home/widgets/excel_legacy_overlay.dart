import 'dart:math' as math;
import 'dart:ui';

import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/features/home/widgets/developer_credits_sheet.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the fullscreen red frosted-blur Excel Legacy experience expanding
/// smoothly in a circular reveal directly from [origin] (the center of the
/// circular red Excel 2026 dock button).
Future<void> showExcelLegacyOverlay(
  BuildContext context, {
  required Offset origin,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 620),
      reverseTransitionDuration: const Duration(milliseconds: 440),
      pageBuilder: (_, animation, ___) =>
          _ExcelLegacyOverlayScreen(routeAnimation: animation),
      transitionsBuilder: (context, animation, _, child) {
        final size = MediaQuery.sizeOf(context);
        final dx = math.max(origin.dx, size.width - origin.dx);
        final dy = math.max(origin.dy, size.height - origin.dy);
        final maxRadius = math.sqrt(dx * dx + dy * dy);
        final curved = CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          reverseCurve: const Cubic(0.4, 0.0, 0.8, 0.2),
        );
        return AnimatedBuilder(
          animation: curved,
          builder: (context, _) {
            final radius = 34.0 + (maxRadius - 34.0) * curved.value;
            return ClipPath(
              clipper: _CircleRevealClipper(center: origin, radius: radius),
              child: child,
            );
          },
        );
      },
    ),
  );
}

class _CircleRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  const _CircleRevealClipper({
    required this.center,
    required this.radius,
  });

  @override
  Path getClip(Size size) {
    return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) {
    return oldClipper.center != center || oldClipper.radius != radius;
  }
}

class _LogoEntry {
  final String year;
  final String path;
  final bool isWhite2026;

  const _LogoEntry({
    required this.year,
    required this.path,
    this.isWhite2026 = false,
  });
}

const List<_LogoEntry> _legacyLogos = [
  _LogoEntry(year: '2007', path: 'assets/logos/marks/2007.png'),
  _LogoEntry(year: '2008', path: 'assets/logos/marks/2008.png'),
  _LogoEntry(year: '2009', path: 'assets/logos/marks/2009.png'),
  _LogoEntry(year: '2010', path: 'assets/logos/marks/2010.png'),
  _LogoEntry(year: '2011', path: 'assets/logos/marks/2011.png'),
  _LogoEntry(year: '2012', path: 'assets/logos/marks/2012.png'),
  _LogoEntry(year: '2013', path: 'assets/logos/marks/2013.png'),
  _LogoEntry(year: '2014', path: 'assets/logos/marks/2014.png'),
  _LogoEntry(year: '2015', path: 'assets/logos/marks/2015.png'),
  _LogoEntry(year: '2016', path: 'assets/logos/marks/2016.png'),
  _LogoEntry(year: '2017', path: 'assets/logos/marks/2017.png'),
  _LogoEntry(year: '2018', path: 'assets/logos/marks/2018.png'),
  _LogoEntry(year: '2019', path: 'assets/logos/marks/2019.png'),
  _LogoEntry(year: '2020', path: 'assets/logos/marks/2020.png'),
  _LogoEntry(year: '2021', path: 'assets/logos/marks/2021.png'),
  _LogoEntry(year: '2022', path: 'assets/logos/marks/2022.png'),
  _LogoEntry(year: '2023', path: 'assets/logos/marks/2023.png'),
  _LogoEntry(year: '2024', path: 'assets/logos/marks/2024.png'),
  _LogoEntry(year: '2025', path: 'assets/logos/marks/2025.png'),
  _LogoEntry(
    year: '2026',
    path: ExcelAssets.logoLockup,
    isWhite2026: true,
  ),
];

/// Full, unclipped color Excel 2026 emblem cropped from `excel_2026_lockup.png`.
class _Legacy2026ColorMark extends StatelessWidget {
  final double size;

  const _Legacy2026ColorMark({required this.size});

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

class _ExcelLegacyOverlayScreen extends StatefulWidget {
  final Animation<double> routeAnimation;

  const _ExcelLegacyOverlayScreen({required this.routeAnimation});

  @override
  State<_ExcelLegacyOverlayScreen> createState() =>
      _ExcelLegacyOverlayScreenState();
}

class _ExcelLegacyOverlayScreenState extends State<_ExcelLegacyOverlayScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey _creditsButtonKey = GlobalKey();
  late final AnimationController _wordmarkController;

  int _logoIndex = 0;
  int _sequenceToken = 0;
  bool _isCreditsOpen = false;

  @override
  void initState() {
    super.initState();
    _wordmarkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _runCleanSequence();
  }

  Future<void> _runCleanSequence() async {
    final token = ++_sequenceToken;
    if (!mounted) return;
    setState(() => _logoIndex = 0);

    final totalSteps = _legacyLogos.length - 1; // 19 transitions (2007 -> 2026)
    for (int i = 1; i < _legacyLogos.length; i++) {
      // Calm start -> gently accelerates toward the end (ease-in bezier feel),
      // with a brief deliberate breath right on 2025 before the 2026 finale.
      final progress = (i - 1) / (totalSteps - 1);
      final int delayMs;
      if (i == totalSteps) {
        delayMs = 740; // deliberate breath on 2025 -> 2026 reveal
      } else {
        // Starts calm (~1060ms), accelerates smoothly toward ~360ms near 2024
        final eased = const Cubic(0.55, 0.0, 0.85, 0.35).transform(progress);
        delayMs = lerpDouble(1060.0, 360.0, eased)!.round();
      }
      await Future.delayed(Duration(milliseconds: delayMs));
      if (!mounted || token != _sequenceToken) return;
      setState(() => _logoIndex = i);
    }
  }

  void _replayFlow() {
    _runCleanSequence();
  }

  @override
  void dispose() {
    _sequenceToken++;
    _wordmarkController.dispose();
    super.dispose();
  }

  Future<void> _openCredits() async {
    setState(() => _isCreditsOpen = true);
    await showDeveloperCreditsOverlay(context);
    if (mounted) setState(() => _isCreditsOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final current = _legacyLogos[_logoIndex];
    final is2026 = current.isWhite2026;

    return PredictiveBackWrapper(
      onBack: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: const Color(0xFF6B0A32),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _replayFlow,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Pre-baked blurred Multiverse texture + exact original red glass gradient
            // (zero live 34-sigma BackdropFilter on every frame!)
            Stack(
              fit: StackFit.expand,
              children: [
                const RepaintBoundary(
                  child: ExcelAmbientBackground(
                    usePreblurred: true,
                    child: SizedBox.expand(),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xD9C81D5E),
                        Color(0xE09C1449),
                        Color(0xEB6B0A32),
                      ],
                      stops: [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ],
            ),

            // Main content fades away calmly when Credits opens on top
            AnimatedOpacity(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              opacity: _isCreditsOpen ? 0.0 : 1.0,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  0,
                  topPad + 16,
                  0,
                  bottomPad + ExcelSpacing.md,
                ),
                child: Column(
                children: [
                  const Spacer(flex: 1),

                  // Clean, uncrowded, HUGE single-emblem showcase:
                  // Logo + year share ONE AnimatedSwitcher so they are 100% frame-synced!
                  // Special 2025 -> 2026 finale adds a gentle scale bloom & soft radial glow.
                  Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Soft luminous aura that blooms subtly behind the 2026 finale
                      IgnorePointer(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 1100),
                          curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                          opacity: is2026 ? 1.0 : 0.0,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 1200),
                            curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                            scale: is2026 ? 1.0 : 0.65,
                            child: Container(
                              width: 280,
                              height: 280,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.24),
                                    const Color(0xFFFFB3CE)
                                        .withValues(alpha: 0.12),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.45, 1.0],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 274,
                        width: double.infinity,
                        child: AnimatedSwitcher(
                          duration: Duration(
                            milliseconds: is2026 ? 1120 : 540,
                          ),
                          // Natural overlapping blur -> unblur morph: outgoing softens
                          // into mist while the next emblem condenses cleanly out of it.
                          switchInCurve: is2026
                              ? const Interval(
                                  0.20,
                                  1.0,
                                  curve: Cubic(0.16, 1.0, 0.3, 1.0),
                                )
                              : const Interval(
                                  0.24,
                                  1.0,
                                  curve: Cubic(0.22, 1.0, 0.36, 1.0),
                                ),
                          switchOutCurve: is2026
                              ? const Interval(
                                  0.0,
                                  0.52,
                                  curve: Curves.easeInOutCubic,
                                )
                              : const Interval(
                                  0.0,
                                  0.58,
                                  curve: Curves.easeInOutCubic,
                                ),
                          transitionBuilder: (child, animation) {
                            final isIncoming2026 =
                                child.key == const ValueKey('era-2026');
                            final isCurrent =
                                child.key == ValueKey('era-${current.year}');
                            return AnimatedBuilder(
                              animation: animation,
                              child: child,
                              builder: (context, inner) {
                                final t = animation.value;
                                final blurSigma =
                                    (1.0 - t) * (isIncoming2026 ? 18.0 : 14.0);
                                final scale = isIncoming2026
                                    ? lerpDouble(0.82, 1.0, t)!
                                    : (isCurrent
                                        ? lerpDouble(0.92, 1.0, t)!
                                        : lerpDouble(1.06, 1.0, t)!);
                                return Opacity(
                                  opacity: t,
                                  child: Transform.scale(
                                    scale: scale,
                                    child: blurSigma > 0.3
                                        ? ImageFiltered(
                                            imageFilter: ImageFilter.blur(
                                              sigmaX: blurSigma,
                                              sigmaY: blurSigma,
                                            ),
                                            child: inner,
                                          )
                                        : inner,
                                  ),
                                );
                              },
                            );
                          },
                          child: Center(
                            key: ValueKey('era-${current.year}'),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 204,
                                  height: 204,
                                  child: is2026
                                      ? const _Legacy2026ColorMark(size: 204)
                                      : Image.asset(
                                          current.path,
                                          width: 204,
                                          height: 204,
                                          fit: BoxFit.contain,
                                          cacheWidth: 640,
                                        ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  current.year,
                                  style: ExcelTypography.flex(
                                    fontSize: is2026 ? 32 : 24,
                                    wght: is2026 ? 920 : 760,
                                    wdth: is2026 ? 116 : 104,
                                    rond: is2026 ? 100 : 40,
                                    slnt: is2026 ? -6 : 0,
                                    letterSpacing: is2026 ? -0.6 : 2.0,
                                    color: Colors.white.withValues(
                                      alpha: is2026 ? 1.0 : 0.92,
                                    ),
                                    tabularNums: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 20),

                // Kinetic Variable-Font Magic: Inspire / Innovate / Engineer
                AnimatedBuilder(
                  animation: _wordmarkController,
                  builder: (context, _) {
                    final v = _wordmarkController.value;
                    double p(double start, double span) =>
                        Curves.easeOutCubic.transform(
                          ((v - start) / span).clamp(0.0, 1.0),
                        );
                    final p1 = p(0.0, 0.55);
                    final p2 = p(0.18, 0.55);
                    final p3 = p(0.36, 0.55);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.translate(
                          offset: Offset(0, (1 - p1) * 14),
                          child: Opacity(
                            opacity: p1,
                            child: Text(
                              'INSPIRE',
                              style: ExcelTypography.flex(
                                fontSize: 38,
                                wght: lerpDouble(240, 320, p1)!,
                                wdth: lerpDouble(54, 68, p1)!,
                                rond: 10,
                                letterSpacing: lerpDouble(6.0, 3.2, p1)!,
                                height: 0.96,
                                color: Colors.white.withValues(alpha: 0.90),
                              ),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(0, (1 - p2) * 16),
                          child: Opacity(
                            opacity: p2,
                            child: Text(
                              'INNOVATE',
                              style: ExcelTypography.flex(
                                fontSize: 42,
                                wght: lerpDouble(500, 900, p2)!,
                                wdth: lerpDouble(90, 122, p2)!,
                                rond: lerpDouble(20, 100, p2)!,
                                slnt: lerpDouble(0, -8.5, p2)!,
                                letterSpacing: lerpDouble(1.0, -1.6, p2)!,
                                height: 0.96,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(0, (1 - p3) * 18),
                          child: Opacity(
                            opacity: p3,
                            child: Text(
                              'ENGINEER',
                              style: ExcelTypography.flex(
                                fontSize: 36,
                                wght: lerpDouble(400, 860, p3)!,
                                wdth: lerpDouble(80, 108, p3)!,
                                rond: lerpDouble(15, 85, p3)!,
                                letterSpacing: lerpDouble(2.5, -0.6, p3)!,
                                height: 1.02,
                                color: Colors.white.withValues(alpha: 0.95),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 18),

                // Large, effortlessly readable About copy (no cramped small card)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ExcelSpacing.pageMargin + 4,
                  ),
                  child: Text(
                    "Excel, the nation's second and South India's first ever techno-managerial fest of its kind, was started in 2001 by the students of Govt. Model Engineering College, Kochi. Join us for our 26th edition.",
                    textAlign: TextAlign.center,
                    style: ExcelTypography.bodyMd(
                      color: Colors.white.withValues(alpha: 0.96),
                    ).copyWith(fontSize: 18, height: 1.56),
                  ),
                ),

                const Spacer(flex: 1),

                // Bottom action row mirrors the main dock: Website + Credits pills on left,
                // solid WHITE 76x76 close (`×`) circle sitting EXACTLY where the red dock button was!
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ExcelSpacing.pageMargin,
                  ),
                  child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Material(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: ExcelRadius.pill,
                              child: InkWell(
                                onTap: () => launchUrl(
                                  Uri.parse('https://www.excelmec.org/'),
                                ),
                                borderRadius: ExcelRadius.pill,
                                child: SizedBox(
                                  height: 52,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Website',
                                        style: ExcelTypography.labelLg(
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const HugeIcon(
                                        icon: HugeIcons.strokeRoundedGlobe02,
                                        color: Colors.white,
                                        size: 17,
                                        strokeWidth: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Material(
                              key: _creditsButtonKey,
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: ExcelRadius.pill,
                              child: InkWell(
                                onTap: _openCredits,
                                borderRadius: ExcelRadius.pill,
                                child: SizedBox(
                                  height: 52,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const HugeIcon(
                                        icon: HugeIcons.strokeRoundedCode,
                                        color: Colors.white,
                                        size: 17,
                                        strokeWidth: 2,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Credits',
                                        style: ExcelTypography.labelLg(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Morphing 68x68 dock button: smoothly transitions between the solid red
                    // Excel 2026 logo button and the solid white `×` close button!
                    AnimatedBuilder(
                      animation: widget.routeAnimation,
                      builder: (context, _) {
                        final t = Curves.easeOutCubic.transform(
                          widget.routeAnimation.value.clamp(0.0, 1.0),
                        );
                        final bg = Color.lerp(
                          ExcelColors.lightScheme.primary,
                          Colors.white,
                          t,
                        )!;
                        final logoOpacity = (1.0 - t * 2.0).clamp(0.0, 1.0);
                        final closeOpacity = ((t - 0.30) / 0.70).clamp(0.0, 1.0);

                        return Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: bg,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.20 * t),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                                spreadRadius: -2,
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              customBorder: const CircleBorder(),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Opacity(
                                    opacity: logoOpacity,
                                    child: Transform.rotate(
                                      angle: -t * 0.65,
                                      child: Transform.scale(
                                        scale: 1.0 - t * 0.35,
                                        child: Image.asset(
                                          ExcelAssets.logoWhite,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: closeOpacity,
                                    child: Transform.rotate(
                                      angle: (1.0 - t) * 0.75,
                                      child: Transform.scale(
                                        scale: 0.65 + 0.35 * t,
                                        child: const Icon(
                                          Icons.close_rounded,
                                          color: Color(0xFF9C1449),
                                          size: 32,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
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
    );
  }
}

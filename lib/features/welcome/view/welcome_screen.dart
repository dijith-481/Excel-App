import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/navigation/main_navigation_screen.dart';
import 'package:excelapp2025/features/welcome/bloc/welcome_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';
import 'package:hugeicons/hugeicons.dart';

/// Research-backed calm onboarding timing & curves (iOS HIG / M3 Emphasized Decelerate):
/// smooth, zero bounce, effortless page-turn feel.
const Duration _kCalmDuration = Duration(milliseconds: 460);
const Duration _kCardEnterDuration = Duration(milliseconds: 1800);
const Duration _kIndicatorDuration = Duration(milliseconds: 220);
const Curve _kCalmCurve = Cubic(0.05, 0.7, 0.1, 1.0);

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WelcomeBloc(),
      child: Scaffold(
        body: BlocListener<WelcomeBloc, WelcomeState>(
          listener: (context, state) {
            if (state is WelcomeNavigateToHomeActionState) {
              // Instant clean handoff so Home's own staggered GPU entrance
              // (logo -> title/tagline -> card -> dock) takes center stage smoothly!
              Navigator.of(context).pushReplacement(
                PageRouteBuilder(
                  opaque: true,
                  transitionDuration: Duration.zero,
                  pageBuilder: (_, __, ___) => const MainNavigationScreen(),
                ),
              );
            }
          },
          child: const WelcomeScreenView(),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  final String leadLine;
  final String heroWord;
  final String body;
  final double heroWght;
  final double heroWdth;
  final double heroRond;
  final String? showcaseImage;

  const _OnboardingSlide({
    required this.leadLine,
    required this.heroWord,
    required this.body,
    required this.heroWght,
    required this.heroWdth,
    required this.heroRond,
    this.showcaseImage,
  });
}

const List<_OnboardingSlide> _slides = [
  _OnboardingSlide(
    leadLine: 'Step into the',
    heroWord: 'Multiverse...',
    body:
        '26th edition of South India\'s premier techno-managerial fest at Govt. Model Engineering College, Kochi.',
    heroWght: 890,
    heroWdth: 136,
    heroRond: 100,
  ),
  _OnboardingSlide(
    leadLine: 'Three days of',
    heroWord: 'pure Excel.',
    body:
        'Late-night builds, loud stages, packed corridors, and the kind of campus chaos you only get once a year at MEC.',
    heroWght: 870,
    heroWdth: 128,
    heroRond: 88,
    showcaseImage: 'assets/reels/ob_slide2_build.webp',
  ),
  _OnboardingSlide(
    leadLine: 'Make it',
    heroWord: 'yours.',
    body:
        'Save what matters, skip the chaos, and keep your fest pass one tap away.',
    heroWght: 880,
    heroWdth: 126,
    heroRond: 96,
    showcaseImage: 'assets/reels/ob_slide3_team.webp',
  ),
];

/// Full, unclipped transparent Excel 2026 emblem extracted from
/// `excel_2026_lockup.png` (emblem rows 80..365 of 521; text starts at 386).
class _Excel2026Emblem extends StatelessWidget {
  final double size;

  const _Excel2026Emblem({required this.size});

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

class WelcomeScreenView extends StatefulWidget {
  const WelcomeScreenView({super.key});

  @override
  State<WelcomeScreenView> createState() => _WelcomeScreenViewState();
}

class _WelcomeScreenViewState extends State<WelcomeScreenView>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _ambientController;
  late final AnimationController _textIntroController;
  late final AnimationController _cardsController;
  Timer? _cardsDelayTimer;

  int _currentPage = 0;
  int _targetPage = 0;
  DateTime? _lastNextTap;
  double _pageOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();

    _textIntroController = AnimationController(
      vsync: this,
      duration: _kCalmDuration,
    )..forward();

    _cardsController = AnimationController(
      vsync: this,
      duration: _kCardEnterDuration,
    );
    _cardsDelayTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) _cardsController.forward();
    });

    _pageController.addListener(() {
      final page = _pageController.page ?? 0.0;
      if ((page - _pageOffset).abs() > 0.001) {
        setState(() => _pageOffset = page);
      }
    });
  }

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      // Pre-decode Home's opening hero image so Onboarding -> Home is instant & silky.
      precacheImage(
        ResizeImage(
          const AssetImage('assets/reels/ob_slide2_build.webp'),
          width: 960,
        ),
        context,
      );
      precacheImage(const AssetImage(ExcelAssets.logoLockup), context);
    }
  }

  @override
  void dispose() {
    _cardsDelayTimer?.cancel();
    _pageController.dispose();
    _ambientController.dispose();
    _textIntroController.dispose();
    _cardsController.dispose();
    super.dispose();
  }

  void _onNextPressed() {
    final now = DateTime.now();
    final isRapid =
        _lastNextTap != null && now.difference(_lastNextTap!).inMilliseconds < 650;
    _lastNextTap = now;

    if (_targetPage < _slides.length - 1) {
      _targetPage++;
      _pageController.animateToPage(
        _targetPage,
        duration: Duration(milliseconds: isRapid ? 260 : 620),
        curve: isRapid ? Curves.easeOutCubic : Curves.easeInOutCubic,
      );
    } else {
      context.read<WelcomeBloc>().add(GetStartedButtonClickedEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    // 0.0 on Slide 1 -> 1.0 on Slides 2 & 3
    final double splitProgress = _pageOffset.clamp(0.0, 1.0);
    // Sync Slide 1 floating cards directly with the page swipe (same calm pace as text/logo).
    final double heroCardPresence = Curves.easeInOut.transform(
      (1.0 - _pageOffset).clamp(0.0, 1.0),
    );

    return Scaffold(
      backgroundColor: surfaces.onboardingBase,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Upper full-bleed showcase artwork (Slides 2 & 3) revealed behind
          //    the single unified frosted-glass sheet as it slides down.
          if (splitProgress > 0.005)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: lerpDouble(
                size.height * 0.64,
                size.height * 0.45,
                (_pageOffset - 1.0).clamp(0.0, 1.0),
              )!,
              child: Opacity(
                opacity: (splitProgress * 1.4).clamp(0.0, 1.0),
                child: _UpperShowcaseArtwork(
                  pageOffset: _pageOffset,
                  ambientAnimation: _ambientController,
                ),
              ),
            ),

          // 2. ONE SINGLE unified frosted-glass sheet across all 3 slides.
          //    The Slide 1 Multiverse plasma image + energy orbs live INSIDE the
          //    exact same clipped sheet so they move at the EXACT same speed and
          //    never show a straight top cutoff line!
          Positioned.fill(
            child: _ContinuousFrostedGlassSheet(
              splitProgress: splitProgress,
              ridgeShift: (_pageOffset - 1.0).clamp(0.0, 1.0),
              surfaceColor: surfaces.onboardingBase,
              isDark: isDark,
              ambientAnimation: _ambientController,
            ),
          ),

          // 6. Faint monochrome floating rounded-rectangle highlight cards (Slide 1)
          if (heroCardPresence > 0.01)
            IgnorePointer(
              child: _FloatingHighlightCards(
                ambientAnimation: _ambientController,
                introAnimation: _cardsController,
                presence: heroCardPresence,
                isDark: isDark,
              ),
            ),

          // 7. Interactive PageView content + bottom controls.
          //    Horizontal padding lives INSIDE each slide (not wrapping PageView)
          //    so swiping text never clips sharply at an inner 20px wall.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: ExcelSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _slides.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                          if ((_targetPage - index).abs() == 1 ||
                              !_pageController.position.isScrollingNotifier.value) {
                            _targetPage = index;
                          }
                        });
                      },
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        final distance = (index - _pageOffset).abs().clamp(0.0, 1.0);
                        final easedFocus = Curves.easeInOut.transform(
                          (1.0 - distance * 1.45).clamp(0.0, 1.0),
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ExcelSpacing.pageMargin,
                          ),
                          child: index == 0
                              ? _HeroSlideView(
                                  slide: slide,
                                  ambientAnimation: _ambientController,
                                  introAnimation: _textIntroController,
                                  cardsIntroAnimation: _cardsController,
                                  focusFactor: easedFocus,
                                )
                              : _SplitEditorialSlideView(
                                  slide: slide,
                                  ambientAnimation: _ambientController,
                                  introAnimation: _textIntroController,
                                  focusFactor: easedFocus,
                                ),
                        );
                      },
                    ),
                  ),

                  // Bottom navigation row: progress dots + refined primary Next pill
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ExcelSpacing.pageMargin,
                      0,
                      ExcelSpacing.pageMargin,
                      ExcelSpacing.sm,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _ProgressDots(
                          count: _slides.length,
                          currentIndex: _currentPage,
                          activeColor: scheme.primary,
                          inactiveColor: scheme.primary.withValues(
                            alpha: isDark ? 0.28 : 0.18,
                          ),
                        ),
                        _PrimaryNextButton(
                          morphProgress: (_pageOffset - 1.0).clamp(0.0, 1.0),
                          onPressed: _onNextPressed,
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
    );
  }
}

/// Zero-allocation soft radial glows & drifting circles roaming the ENTIRE screen
/// (top, middle, AND bottom) behind the frosted glass — zero MaskFilter.blur.
class _FloatingEnergyShapesPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final double splitProgress;

  _FloatingEnergyShapesPainter({
    required this.progress,
    required this.isDark,
    required this.splitProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2 * math.pi;
    final fade = (1.0 - splitProgress * 0.45).clamp(0.0, 1.0);

    void drawSoftBlob(Offset c, double r, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha * fade),
            color.withValues(alpha: alpha * 0.48 * fade),
            color.withValues(alpha: alpha * 0.12 * fade),
            Colors.transparent,
          ],
          stops: const [0.0, 0.36, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    // Larger wide-roaming energy blooms sweeping smoothly across every corner
    drawSoftBlob(
      Offset(
        size.width * (0.50 + 0.50 * math.sin(t)),
        size.height * (0.24 + 0.24 * math.cos(t * 0.9)),
      ),
      260,
      const Color(0xFFC81D5E),
      isDark ? 0.48 : 0.38,
    );
    drawSoftBlob(
      Offset(
        size.width * (0.50 + 0.52 * math.cos(t * 0.8 + 1.1)),
        size.height * (0.50 + 0.34 * math.sin(t * 1.1)),
      ),
      245,
      const Color(0xFFFC5929),
      isDark ? 0.42 : 0.32,
    );
    drawSoftBlob(
      Offset(
        size.width * (0.48 + 0.48 * math.sin(t * 1.0 + 2.4)),
        size.height * (0.78 + 0.22 * math.cos(t * 1.2 + 0.6)),
      ),
      240,
      const Color(0xFF00838F),
      isDark ? 0.40 : 0.30,
    );
    drawSoftBlob(
      Offset(
        size.width * (0.50 - 0.48 * math.sin(t * 1.1 + 0.5)),
        size.height * (0.68 - 0.30 * math.cos(t * 0.7)),
      ),
      220,
      const Color(0xFFFF5C8A),
      isDark ? 0.36 : 0.28,
    );

    // Bigger soft luminous orbs sweeping across the entire canvas
    final orbs = [
      (0.24, 0.26, 0.44, 0.28, 80.0, const Color(0xFFFF4D82), 1.0, 0.0),
      (0.76, 0.36, 0.38, 0.40, 68.0, const Color(0xFFFC5929), 1.3, 1.5),
      (0.50, 0.66, 0.48, 0.30, 88.0, const Color(0xFFC81D5E), 0.9, 2.3),
      (0.32, 0.80, 0.42, 0.24, 72.0, const Color(0xFF00838F), 1.2, 3.2),
      (0.68, 0.16, 0.40, 0.26, 62.0, const Color(0xFFFF8A65), 1.4, 4.1),
      (0.44, 0.48, 0.46, 0.34, 58.0, const Color(0xFFFF5C8A), 1.1, 5.2),
      (0.20, 0.56, 0.36, 0.36, 54.0, const Color(0xFF00838F), 1.5, 0.9),
      (0.80, 0.74, 0.38, 0.28, 56.0, const Color(0xFFC81D5E), 1.2, 2.8),
    ];

    for (final o in orbs) {
      final cx = size.width * (o.$1 + o.$3 * math.sin(t * o.$7 + o.$8));
      final cy = size.height * (o.$2 + o.$4 * math.cos(t * (o.$7 * 0.85) + o.$8));
      drawSoftBlob(
        Offset(cx, cy),
        o.$5,
        o.$6,
        isDark ? 0.40 : 0.28,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingEnergyShapesPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.splitProgress != splitProgress;
  }
}

/// Faint monochrome rounded-rectangle highlight cards softly blended into the
/// frosted Slide 1 scene, drifting in organic non-uniform paths.
class _FloatingHighlightCards extends StatelessWidget {
  final Animation<double> ambientAnimation;
  final Animation<double> introAnimation;
  final double presence;
  final bool isDark;

  const _FloatingHighlightCards({
    required this.ambientAnimation,
    required this.introAnimation,
    required this.presence,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // 5 calm floating cards arranged strictly in the lower open space below
    // the raised hero logo & headline — zero cards cluttering the top.
    final specs = [
      _CardSpec(
        image: 'assets/reels/dl_card_1798567025297.webp',
        anchorX: 0.03,
        anchorY: 0.67,
        ampX: 18,
        ampY: 9,
        freqX: 1.0,
        freqY: 1.2,
        phase: 0.3,
        size: const Size(102, 62),
        angle: -0.14,
        delay: 0.0,
        scatterY: 60,
      ),
      _CardSpec(
        image: 'assets/reels/dl_card_fireworks.webp',
        anchorX: 0.24,
        anchorY: 0.77,
        ampX: 16,
        ampY: 9,
        freqX: 0.85,
        freqY: 1.1,
        phase: 1.8,
        size: const Size(68, 84),
        angle: 0.09,
        delay: 0.08,
        scatterY: 65,
      ),
      _CardSpec(
        image: 'assets/reels/dl_card_hoodie_crowd.webp',
        anchorX: 0.43,
        anchorY: 0.68,
        ampX: 18,
        ampY: 10,
        freqX: 1.1,
        freqY: 0.9,
        phase: 3.1,
        size: const Size(72, 90),
        angle: -0.07,
        delay: 0.14,
        scatterY: 65,
      ),
      _CardSpec(
        image: 'assets/reels/dl_card_students_mic.webp',
        anchorX: 0.61,
        anchorY: 0.78,
        ampX: 16,
        ampY: 9,
        freqX: 0.75,
        freqY: 1.0,
        phase: 4.5,
        size: const Size(68, 84),
        angle: 0.12,
        delay: 0.20,
        scatterY: 70,
      ),
      _CardSpec(
        image: 'assets/reels/dl_card_concert_trio.webp',
        anchorX: 0.72,
        anchorY: 0.68,
        ampX: 18,
        ampY: 10,
        freqX: 0.95,
        freqY: 1.15,
        phase: 5.4,
        size: const Size(98, 60),
        angle: -0.12,
        delay: 0.26,
        scatterY: 65,
      ),
    ];

    return AnimatedBuilder(
      animation: Listenable.merge([ambientAnimation, introAnimation]),
      builder: (context, _) {
        final t = ambientAnimation.value * 2 * math.pi;

        return Stack(
          children: specs.map((spec) {
            final localIntro =
                ((introAnimation.value - spec.delay) / (1.0 - spec.delay))
                    .clamp(0.0, 1.0);
            final easedIntro = Curves.easeInOut.transform(localIntro);
            final exitProgress = 1.0 - presence;

            final tx = size.width * spec.anchorX +
                math.sin(t * spec.freqX + spec.phase) * spec.ampX;
            // Same calm motion for BOTH appear and disappear:
            // gentle fade + soft 0.94 <-> 1.0 scale + subtle 14px vertical drift.
            final ty = size.height * spec.anchorY -
                spec.size.height / 2 +
                math.cos(t * spec.freqY + spec.phase) * spec.ampY +
                (1 - easedIntro) * 14.0 -
                exitProgress * 14.0;

            final opacity = (easedIntro * presence).clamp(0.0, 1.0);
            final scale = ((0.94 + 0.06 * easedIntro) * (0.94 + 0.06 * presence))
                .clamp(0.01, 1.0);

            return Positioned(
              left: tx,
              top: ty,
              child: Opacity(
                opacity: opacity,
                child: Transform.rotate(
                  angle: spec.angle + math.sin(t * 0.5 + spec.phase) * 0.045,
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: spec.size.width,
                      height: spec.size.height,
                      decoration: BoxDecoration(
                        borderRadius: ExcelRadius.mdAll,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.36 : 0.12,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: ExcelRadius.mdAll,
                        child: Image.asset(
                          spec.image,
                          width: spec.size.width,
                          height: spec.size.height,
                          fit: BoxFit.cover,
                          cacheWidth: 220,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _OnboardingLoopVideo extends StatefulWidget {
  final String assetPath;
  final String posterAsset;

  const _OnboardingLoopVideo({
    required this.assetPath,
    required this.posterAsset,
  });

  @override
  State<_OnboardingLoopVideo> createState() => _OnboardingLoopVideoState();
}

class _OnboardingLoopVideoState extends State<_OnboardingLoopVideo> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final ctrl = VideoPlayerController.asset(
      widget.assetPath,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = ctrl;
    ctrl.initialize().then((_) {
      if (!mounted) return;
      ctrl
        ..setLooping(true)
        ..setVolume(0.0)
        ..play();
      setState(() => _ready = true);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(widget.posterAsset, fit: BoxFit.cover, cacheWidth: 900),
        if (_ready && ctrl != null)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 350),
            opacity: _ready ? 1.0 : 0.0,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: ctrl.value.size.width,
                height: ctrl.value.size.height,
                child: VideoPlayer(ctrl),
              ),
            ),
          ),
      ],
    );
  }
}

class _CardSpec {
  final String image;
  final double anchorX;
  final double anchorY;
  final double ampX;
  final double ampY;
  final double freqX;
  final double freqY;
  final double phase;
  final Size size;
  final double angle;
  final double delay;
  final double scatterY;

  const _CardSpec({
    required this.image,
    required this.anchorX,
    required this.anchorY,
    required this.ampX,
    required this.ampY,
    required this.freqX,
    required this.freqY,
    required this.phase,
    required this.size,
    required this.angle,
    required this.delay,
    required this.scatterY,
  });
}

/// Full-bleed upper artwork revealed as the single frosted glass sheet slides down.
class _UpperShowcaseArtwork extends StatelessWidget {
  final double pageOffset;
  final Animation<double> ambientAnimation;

  const _UpperShowcaseArtwork({
    required this.pageOffset,
    required this.ambientAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Smooth horizontal parallax + cross-scale morph between Slide 2 and Slide 3
    final t = (pageOffset - 1.0).clamp(0.0, 1.0);
    final slide2Opacity = (1.0 - t * 1.05).clamp(0.0, 1.0);
    final slide3Opacity = (t * 1.05).clamp(0.0, 1.0);
    // Keep horizontal parallax within the overscan bleed (baseScale >= 1.26 gives
    // 13% bleed per side) so neither image edge can ever show during swipe.
    final slide2ShiftX = -t * width * 0.09;
    final slide3ShiftX = (1.0 - t) * width * 0.09;

    return ClipRect(
      child: AnimatedBuilder(
        animation: ambientAnimation,
        builder: (context, _) {
          final wave = ambientAnimation.value * 2 * math.pi;
          final baseScale = 1.26 + math.sin(wave * 0.65) * 0.02;

          return Stack(
            fit: StackFit.expand,
            children: [
              // Slide 2 artwork glides smoothly left with subtle zoom-out
              if (slide2Opacity > 0.005)
                Transform.translate(
                  offset: Offset(slide2ShiftX, 0),
                  child: Transform.scale(
                    scale: baseScale + t * 0.05,
                    child: Opacity(
                      opacity: slide2Opacity,
                      child: Image.asset(
                        'assets/reels/ob_slide2_build.webp',
                        fit: BoxFit.cover,
                        cacheWidth: 900,
                      ),
                    ),
                  ),
                ),
              // Slide 3 artwork glides cleanly with ~20% zoom framing all 6 friends
              if (slide3Opacity > 0.005)
                Transform.translate(
                  offset: Offset(slide3ShiftX, 0),
                  child: Transform.scale(
                    scale: 1.0,
                    child: Opacity(
                      opacity: slide3Opacity,
                      child: Image.asset(
                        'assets/reels/ob_slide3_team.webp',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.10),
                        cacheWidth: 960,
                      ),
                    ),
                  ),
                ),
              // Cohesive Multiverse ambient tint bridging both photos smoothly
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ExcelColors.brandMagenta.withValues(alpha: 0.14),
                      Colors.transparent,
                      const Color(0xFFFC5929).withValues(alpha: 0.12),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// ONE continuous frosted-glass sheet that covers the full screen on Slide 1
/// and smoothly slides DOWN as the user moves to Slides 2 & 3 — no pop, no
/// secondary blur layer, and 100% finger-tracked during swipe!
class _ContinuousFrostedGlassSheet extends StatelessWidget {
  final double splitProgress;
  final double ridgeShift;
  final Color surfaceColor;
  final bool isDark;
  final Animation<double> ambientAnimation;

  const _ContinuousFrostedGlassSheet({
    required this.splitProgress,
    required this.ridgeShift,
    required this.surfaceColor,
    required this.isDark,
    required this.ambientAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final topOpacity = lerpDouble(
      isDark ? 0.24 : 0.28,
      isDark ? 0.72 : 0.76,
      splitProgress,
    )!;
    final bottomOpacity = lerpDouble(
      isDark ? 0.38 : 0.42,
      isDark ? 0.86 : 0.88,
      splitProgress,
    )!;
    final rimAlpha = (splitProgress * 1.15).clamp(0.0, 1.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipPath(
          clipper: _SculptedGlassClipper(
            splitProgress: splitProgress,
            ridgeShift: ridgeShift,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Base fill + Slide 1 plasma & orbs (all INSIDE the same clip so
              // they move locked to the broken-glass edge with zero top seam!)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surfaceColor.withValues(alpha: topOpacity),
                      surfaceColor.withValues(alpha: bottomOpacity),
                    ],
                  ),
                ),
              ),
              if (splitProgress < 0.99)
                Opacity(
                  opacity: (1.0 - splitProgress).clamp(0.0, 1.0),
                  child: AnimatedBuilder(
                    animation: ambientAnimation,
                    builder: (context, child) {
                      final t = ambientAnimation.value * 2 * math.pi;
                      return Transform.translate(
                        offset: Offset(math.sin(t) * 18, math.cos(t * 0.85) * 14),
                        child: Transform.scale(
                          scale: 1.12 + math.sin(t * 0.6) * 0.03,
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      isDark
                          ? 'assets/images/multiverse_bg_dark.jpg'
                          : 'assets/images/multiverse_bg_light.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              if (splitProgress < 0.99)
                Opacity(
                  opacity: (1.0 - splitProgress).clamp(0.0, 1.0),
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: ambientAnimation,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _FloatingEnergyShapesPainter(
                            progress: ambientAnimation.value,
                            isDark: isDark,
                            splitProgress: 0.0,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              // Corner-positioned moving Multiverse glow on Slides 2 & 3
              if (splitProgress > 0.05)
                Opacity(
                  opacity: splitProgress.clamp(0.0, 1.0),
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: ambientAnimation,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _LowerSheetGlowPainter(
                            progress: ambientAnimation.value,
                            ridgeShift: ridgeShift,
                            isDark: isDark,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              // Balanced frosted-glass blur sitting ON TOP of the plasma & orbs
              // inside the clip — clearly frosted without muting the glow.
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  color: surfaceColor.withValues(
                    alpha: lerpDouble(
                      isDark ? 0.20 : 0.24,
                      isDark ? 0.30 : 0.34,
                      splitProgress,
                    )!,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (rimAlpha > 0.01)
          IgnorePointer(
            child: Opacity(
              opacity: rimAlpha,
              child: CustomPaint(
                painter: _GlassEdgeBevelPainter(
                  splitProgress: splitProgress,
                  ridgeShift: ridgeShift,
                  highlightColor: Colors.white.withValues(alpha: isDark ? 0.10 : 0.38),
                  shadowColor: Colors.transparent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Builds the smooth sculpted frosted-glass edge.
/// At `splitProgress = 0.0` the edge sits above the viewport (`y = -80`), so the
/// glass covers 100% of Slide 1; as `splitProgress -> 1.0` it glides smoothly down
/// to `h * 0.525`.
Path _buildSculptedGlassEdge(
  Size size,
  double splitProgress,
  double ridgeShift, {
  required bool closeBottom,
}) {
  final w = size.width;
  final h = size.height;
  // Already shaped hidden above the top edge on Slide 1 so the faceted glass
  // edge descends smoothly straight down as the user moves to Slide 2.
  final settledY = lerpDouble(h * 0.525, h * 0.42, ridgeShift)!;
  final baseY = lerpDouble(-80.0, settledY, splitProgress)!;

  final pts = <Offset>[
    Offset(0, baseY + lerpDouble(6, -18, ridgeShift)!),
    Offset(w * 0.07, baseY + lerpDouble(18, -6, ridgeShift)!),
    Offset(w * 0.14, baseY + lerpDouble(10, 4, ridgeShift)!),
    Offset(w * 0.22, baseY + lerpDouble(20, 8, ridgeShift)!),
    Offset(w * 0.30, baseY + lerpDouble(4, -2, ridgeShift)!),
    Offset(w * 0.38, baseY + lerpDouble(14, 12, ridgeShift)!),
    Offset(w * 0.46, baseY + lerpDouble(-4, 6, ridgeShift)!),
    Offset(w * 0.54, baseY + lerpDouble(6, 18, ridgeShift)!),
    Offset(w * 0.62, baseY + lerpDouble(-6, 10, ridgeShift)!),
    Offset(w * 0.70, baseY + lerpDouble(8, 22, ridgeShift)!),
    Offset(w * 0.78, baseY + lerpDouble(-2, 12, ridgeShift)!),
    Offset(w * 0.86, baseY + lerpDouble(10, 24, ridgeShift)!),
    Offset(w * 0.93, baseY + lerpDouble(-4, 14, ridgeShift)!),
    Offset(w, baseY + lerpDouble(6, 20, ridgeShift)!),
  ];

  // Softly round each facet corner so it reads as real cut frosted glass.
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (int i = 1; i < pts.length - 1; i++) {
    final prev = pts[i - 1];
    final curr = pts[i];
    final next = pts[i + 1];
    const double t = 0.22;
    final inPt = Offset(curr.dx + (prev.dx - curr.dx) * t, curr.dy + (prev.dy - curr.dy) * t);
    final outPt = Offset(curr.dx + (next.dx - curr.dx) * t, curr.dy + (next.dy - curr.dy) * t);
    path
      ..lineTo(inPt.dx, inPt.dy)
      ..quadraticBezierTo(curr.dx, curr.dy, outPt.dx, outPt.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);

  if (closeBottom) {
    path
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }
  return path;
}

class _SculptedGlassClipper extends CustomClipper<Path> {
  final double splitProgress;
  final double ridgeShift;

  _SculptedGlassClipper({
    required this.splitProgress,
    required this.ridgeShift,
  });

  @override
  Path getClip(Size size) => _buildSculptedGlassEdge(
    size,
    splitProgress,
    ridgeShift,
    closeBottom: true,
  );

  @override
  bool shouldReclip(covariant _SculptedGlassClipper oldClipper) {
    return oldClipper.splitProgress != splitProgress ||
        oldClipper.ridgeShift != ridgeShift;
  }
}

class _LowerSheetGlowPainter extends CustomPainter {
  final double progress;
  final double ridgeShift;
  final bool isDark;

  _LowerSheetGlowPainter({
    required this.progress,
    required this.ridgeShift,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2 * math.pi;

    void blob(Offset c, double r, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.40),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    // Push larger, richer orbs into distinct corners away from the center:
    // Slide 2: bottom-left & mid-right; Slide 3: top-left edge & bottom-right.
    blob(
      Offset(
        size.width * (lerpDouble(0.10, 0.88, ridgeShift)! + 0.08 * math.sin(t * 0.9)),
        size.height * (lerpDouble(0.90, 0.62, ridgeShift)! + 0.06 * math.cos(t * 1.1)),
      ),
      265,
      const Color(0xFFC81D5E),
      isDark ? 0.52 : 0.44,
    );
    blob(
      Offset(
        size.width * (lerpDouble(0.92, 0.12, ridgeShift)! + 0.08 * math.cos(t * 0.8 + 1.2)),
        size.height * (lerpDouble(0.64, 0.92, ridgeShift)! + 0.06 * math.sin(t * 1.0)),
      ),
      250,
      const Color(0xFFFC5929),
      isDark ? 0.46 : 0.38,
    );
    blob(
      Offset(
        size.width * (lerpDouble(0.84, 0.90, ridgeShift)! + 0.06 * math.sin(t * 1.1 + 2.5)),
        size.height * (lerpDouble(0.96, 0.84, ridgeShift)! + 0.05 * math.cos(t * 0.9)),
      ),
      235,
      const Color(0xFF00838F),
      isDark ? 0.44 : 0.34,
    );
  }

  @override
  bool shouldRepaint(covariant _LowerSheetGlowPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ridgeShift != ridgeShift ||
        oldDelegate.isDark != isDark;
  }
}

class _GlassEdgeBevelPainter extends CustomPainter {
  final double splitProgress;
  final double ridgeShift;
  final Color highlightColor;
  final Color shadowColor;

  _GlassEdgeBevelPainter({
    required this.splitProgress,
    required this.ridgeShift,
    required this.highlightColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final edge = _buildSculptedGlassEdge(
      size,
      splitProgress,
      ridgeShift,
      closeBottom: false,
    );

    if (shadowColor.a > 0) {
      final shadowPaint = Paint()
        ..color = shadowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawPath(edge.shift(const Offset(0, 1)), shadowPaint);
    }

    final rimPaint = Paint()
      ..color = highlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(edge, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _GlassEdgeBevelPainter oldDelegate) {
    return oldDelegate.splitProgress != splitProgress ||
        oldDelegate.ridgeShift != ridgeShift ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

/// Slide 1: Centered unclipped Excel 2026 logo + animated Google Sans Flex headline.
class _HeroSlideView extends StatelessWidget {
  final _OnboardingSlide slide;
  final Animation<double> ambientAnimation;
  final Animation<double> introAnimation;
  final Animation<double> cardsIntroAnimation;
  final double focusFactor;

  const _HeroSlideView({
    required this.slide,
    required this.ambientAnimation,
    required this.introAnimation,
    required this.cardsIntroAnimation,
    required this.focusFactor,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: focusFactor.clamp(0.0, 1.0),
      child: AnimatedBuilder(
        animation: Listenable.merge([ambientAnimation, cardsIntroAnimation]),
        builder: (context, _) {
          final t = ambientAnimation.value * 2 * math.pi;
          final breath = (math.sin(t * 2) + 1) * 0.5;
          final cardsEase = Curves.easeInOutCubic.transform(
            cardsIntroAnimation.value.clamp(0.0, 1.0),
          );
          // Starts large & dead-centered (188px), then smoothly shrinks to a
          // comfortable 132px and shifts up as the 5 lower cards appear.
          final logoSize = lerpDouble(188, 132, cardsEase)!;
          final topFlex = (lerpDouble(40, 18, cardsEase)!).round();
          final bottomFlex = (lerpDouble(40, 60, cardsEase)!).round();
          final baseScale = 0.92 + focusFactor * 0.08;
          final scaleX = baseScale * (1.0 + breath * 0.028);
          final scaleY = baseScale * (1.0 - breath * 0.020);

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Spacer(flex: topFlex),
              Transform.translate(
                offset: Offset(0, -breath * 4),
                child: Transform.scale(
                  scaleX: scaleX,
                  scaleY: scaleY,
                  child: _Excel2026Emblem(size: logoSize),
                ),
              ),
              const SizedBox(height: ExcelSpacing.lg),
              _AnimatedVariableHeadline(
                slide: slide,
                ambientAnimation: ambientAnimation,
                introAnimation: introAnimation,
                focusFactor: focusFactor,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: ExcelSpacing.md),
              _DelayedBodyText(
                text: slide.body,
                introAnimation: introAnimation,
                textAlign: TextAlign.center,
              ),
              Spacer(flex: bottomFlex),
            ],
          );
        },
      ),
    );
  }
}

/// Slides 2 & 3: Lower editorial copy resting cleanly over the feathered frosted bottom.
class _SplitEditorialSlideView extends StatelessWidget {
  final _OnboardingSlide slide;
  final Animation<double> ambientAnimation;
  final Animation<double> introAnimation;
  final double focusFactor;

  const _SplitEditorialSlideView({
    required this.slide,
    required this.ambientAnimation,
    required this.introAnimation,
    required this.focusFactor,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: focusFactor.clamp(0.0, 1.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 11),
          _AnimatedVariableHeadline(
            slide: slide,
            ambientAnimation: ambientAnimation,
            introAnimation: introAnimation,
            focusFactor: focusFactor,
            textAlign: TextAlign.left,
          ),
          const SizedBox(height: ExcelSpacing.sm + 4),
          _DelayedBodyText(
            text: slide.body,
            introAnimation: introAnimation,
            textAlign: TextAlign.left,
            horizontalPadding: 0,
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

class _AnimatedVariableHeadline extends StatelessWidget {
  final _OnboardingSlide slide;
  final Animation<double> ambientAnimation;
  final Animation<double> introAnimation;
  final double focusFactor;
  final TextAlign textAlign;

  const _AnimatedVariableHeadline({
    required this.slide,
    required this.ambientAnimation,
    required this.introAnimation,
    required this.focusFactor,
    required this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final align = textAlign == TextAlign.left
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        Text(
          slide.leadLine,
          textAlign: textAlign,
          style: ExcelTypography.flex(
            fontSize: 32,
            wght: 480,
            wdth: 98,
            rond: 40,
            height: 1.10,
            letterSpacing: -0.4,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          slide.heroWord,
          textAlign: textAlign,
          maxLines: 1,
          overflow: TextOverflow.visible,
          style: ExcelTypography.flex(
            fontSize: 32,
            wght: slide.heroWght,
            wdth: slide.heroWdth,
            rond: slide.heroRond,
            slnt: -8,
            height: 1.10,
            letterSpacing: -0.4,
            color: scheme.primary,
          ),
        ),
      ],
    );
  }
}

class _DelayedBodyText extends StatelessWidget {
  final String text;
  final Animation<double> introAnimation;
  final TextAlign textAlign;
  final double horizontalPadding;

  const _DelayedBodyText({
    required this.text,
    required this.introAnimation,
    required this.textAlign,
    this.horizontalPadding = ExcelSpacing.sm,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return AnimatedBuilder(
      animation: introAnimation,
      builder: (context, child) {
        final delayed = ((introAnimation.value - 0.25) / 0.75).clamp(0.0, 1.0);
        final eased = _kCalmCurve.transform(delayed);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, (1 - eased) * 14),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Text(
          text,
          textAlign: textAlign,
          style: ExcelTypography.bodyMd(
            color: scheme.onSurface.withValues(alpha: 0.80),
            tabularNums: true,
          ).copyWith(fontSize: 16, height: 1.5),
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int count;
  final int currentIndex;
  final Color activeColor;
  final Color inactiveColor;

  const _ProgressDots({
    required this.count,
    required this.currentIndex,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: _kIndicatorDuration,
          curve: _kCalmCurve,
          margin: const EdgeInsets.only(right: 6),
          height: 7,
          width: isActive ? 26 : 7,
          decoration: BoxDecoration(
            color: isActive ? activeColor : inactiveColor,
            borderRadius: ExcelRadius.pill,
          ),
        );
      }),
    );
  }
}

/// Clean primary-color pill button whose `Next` -> `Get started` morph is
/// directly coupled to live `pageOffset` so it moves cohesively with the swipe
/// and text (zero delayed snap after swipe completes).
class _PrimaryNextButton extends StatelessWidget {
  final double morphProgress;
  final VoidCallback onPressed;

  const _PrimaryNextButton({
    required this.morphProgress,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final t = morphProgress.clamp(0.0, 1.0);
    final labelStyle = ExcelTypography.labelLg(color: scheme.onPrimary);

    // Measure exact intrinsic widths once per style so width glides smoothly with swipe
    double measure(String text) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      return tp.width;
    }

    final nextWidth = measure('Next');
    final startWidth = measure('Get started');
    final labelWidth = lerpDouble(nextWidth, startWidth, t)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: ExcelRadius.pill,
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: scheme.primary,
        borderRadius: ExcelRadius.pill,
        child: InkWell(
          onTap: onPressed,
          borderRadius: ExcelRadius.pill,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: labelWidth,
                  height: 20,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    clipBehavior: Clip.none,
                    children: [
                      if (t < 0.99)
                        Opacity(
                          opacity: (1.0 - t * 1.4).clamp(0.0, 1.0),
                          child: Text(
                            'Next',
                            maxLines: 1,
                            softWrap: false,
                            style: labelStyle,
                          ),
                        ),
                      if (t > 0.01)
                        Opacity(
                          opacity: ((t - 0.15) / 0.85).clamp(0.0, 1.0),
                          child: Text(
                            'Get started',
                            maxLines: 1,
                            softWrap: false,
                            style: labelStyle,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight02,
                  color: scheme.onPrimary,
                  size: 18,
                  strokeWidth: 2.0,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

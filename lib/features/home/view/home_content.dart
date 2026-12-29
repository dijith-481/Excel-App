import 'dart:async';
import 'dart:ui';

import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/theme_cubit.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/widgets/contact_sheet.dart';
import 'package:excelapp2025/features/home/widgets/reach_us_sheet.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

class _HighlightClip {
  final String category;
  final String title;
  final String subtitle;
  final String image;

  const _HighlightClip({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.image,
  });
}

const List<_HighlightClip> _highlightClips = [
  _HighlightClip(
    category: 'Featured  •  Backstage',
    title: 'Behind the Scenes',
    subtitle: 'Late-night builds, stage rehearsals, and the crew bringing Excel 2026 to life.',
    image: 'assets/images/bts.png',
  ),
  _HighlightClip(
    category: 'Competition  •  CTF',
    title: 'CyberQuest',
    subtitle: 'Fast-paced security battles, flags, and midnight breakthroughs at MEC Kochi.',
    image: 'assets/images/cyberquest.png',
  ),
  _HighlightClip(
    category: 'Highlight  •  Launch',
    title: 'Logo Launch',
    subtitle: 'Unveiling the Multiverse identity for the 26th edition of Excel.',
    image: 'assets/images/lol.png',
  ),
  _HighlightClip(
    category: 'Proshow  •  Night',
    title: 'Blinding Lights',
    subtitle: 'Electric night concerts, laser rigs, and crowds lighting up the campus.',
    image: 'assets/images/blindinglights.png',
  ),
  _HighlightClip(
    category: 'Flagship  •  Keynote',
    title: 'Remap 2.0',
    subtitle: 'Real-time hardware demos, keynote drops, and live stage energy from MEC.',
    image: 'assets/images/remap.png',
  ),
];

/// Full, unclipped transparent Excel 2026 emblem extracted from
/// `excel_2026_lockup.png` (emblem rows 80..365 of 521; text starts at 386).
/// Crossfades smoothly to the crisp white monochrome mark when [whiteBlend] > 0.
class _Excel2026Mark extends StatelessWidget {
  final double size;
  final double whiteBlend;

  const _Excel2026Mark({
    required this.size,
    this.whiteBlend = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const double sourceWidth = 479;
    const double sourceHeight = 521;
    const double cropTopFraction = 72 / sourceHeight;
    const double cropHeightFraction = (376 - 72) / sourceHeight;

    final double fullImageHeight = size / cropHeightFraction;
    final double fullImageWidth = fullImageHeight * (sourceWidth / sourceHeight);

    final colorMark = SizedBox(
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

    if (whiteBlend <= 0.01) return colorMark;

    // Smoothly tint the EXACT same emblem silhouette to monochrome white
    // (preserves alpha, zero image swap or alignment jump!).
    final t = whiteBlend.clamp(0.0, 1.0);
    final m = 1.0 - t;
    final b = 255.0 * t;

    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
        m, 0, 0, 0, b,
        0, m, 0, 0, b,
        0, 0, m, 0, b,
        0, 0, 0, 1, 0,
      ]),
      child: colorMark,
    );
  }
}

/// Unified single-page Home + Reels experience:
/// - Scroll position `0.0`: Centered Excel 2026 logo + thin tall `EXCEL 2026`
///   + tagline + framed Highlight Reel card (left/right/bottom padding above nav).
/// - Scrolling UP smoothly expands the first clip into full-screen Reels and
///   hides the floating nav bar.
/// - Continuing to scroll snaps cleanly through the remaining Reels clips.
/// - Scrolling back DOWN naturally reveals the Home hero and nav bar again!
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final PageController _pageController = PageController();
  late final AnimationController _entranceController;
  double _pageOffset = 0.0; // 0.0 = Centered Hero, 1.0 = Card View, 2.0 = Reel 0 fullscreen, 3.0+ = Reels...
  double _lastNavScrollPage = 0.0;
  bool _isLoopingHome = false;
  bool _lastNavVisible = true;
  int _previewIndex = 0;
  Timer? _cycleTimer;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
    _pageController.addListener(_onPageScroll);
    _cycleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _pageOffset > 1.1) return;
      setState(() {
        _previewIndex = (_previewIndex + 1) % _highlightClips.length;
      });
    });
  }

  void _onPageScroll() {
    final page = _pageController.page ?? 0.0;
    if ((page - _pageOffset).abs() > 0.002) {
      setState(() => _pageOffset = page);
    }

    // Intelligent nav bar:
    // - Always visible on Home Hero (0) and Card View (1).
    // - Inside Reels (page >= 1.22): swiping UP hides it, swiping DOWN shows it!
    bool? shouldShowNav;
    if (page < 1.22) {
      shouldShowNav = true;
      _lastNavScrollPage = page;
    } else {
      final delta = page - _lastNavScrollPage;
      if (delta > 0.025) {
        shouldShowNav = false;
        _lastNavScrollPage = page;
      } else if (delta < -0.025) {
        shouldShowNav = true;
        _lastNavScrollPage = page;
      }
    }

    if (shouldShowNav != null && shouldShowNav != _lastNavVisible) {
      _lastNavVisible = shouldShowNav;
      context.read<IndexCubit>().setNavBarVisible(shouldShowNav);
    }

    // Switch 4-tab nav dock to monochrome while inside the dark Reels player.
    context.read<IndexCubit>().setReelsMode(page >= 1.25);
  }

  bool _onReelScrollNotification(ScrollNotification notification) {
    // Looping past the last Reel smoothly returns straight to the Home screen (page 0).
    if (!_isLoopingHome &&
        notification is ScrollUpdateNotification &&
        notification.metrics.pixels > notification.metrics.maxScrollExtent + 56) {
      _isLoopingHome = true;
      _lastNavVisible = true;
      context.read<IndexCubit>().setNavBarVisible(true);
      _pageController
          .animateToPage(
            0,
            duration: const Duration(milliseconds: 580),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
        _isLoopingHome = false;
        _lastNavScrollPage = 0.0;
      });
    }
    return false;
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _entranceController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _openSheet(Widget Function(BuildContext) builder) {
    showModalBottomSheet<dynamic>(
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.16),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      constraints: BoxConstraints(
        minWidth: MediaQuery.of(context).size.width,
      ),
      context: context,
      builder: (sheetCtx) => PredictiveBackWrapper(
        onBack: () => Navigator.of(sheetCtx).pop(),
        child: Wrap(children: [builder(sheetCtx)]),
      ),
      isDismissible: true,
    ).then((_) {
      if (mounted) context.read<IndexCubit>().updateIndex(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final surfaces = context.excelSurfaces;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenW = MediaQuery.sizeOf(context).width;
    final screenH = MediaQuery.sizeOf(context).height;

    // 3-stop choreography driven directly by `PageView` (`_pageOffset`):
    // - Page 0.0 (Landing Hero): Centered logo + thin tall EXCEL 2026 + tagline,
    //   generous breathing space, and a tiny Reel card peeking at the bottom.
    // - Page 1.0 (Card View): Hero moves UP, EXCEL 2026 thickens slightly, and the
    //   Reel card rises to its full framed card size (nav bar still visible).
    // - Page 2.0 (Fullscreen Reel 0): Auto-snaps to docked top-left header + full
    //   screen Reel with nav bar hidden. Pages 3+ snap cleanly through remaining clips.
    final moveUp = Curves.easeOutCubic.transform(_pageOffset.clamp(0.0, 1.0));
    final dock = Curves.easeInOutCubic.transform((_pageOffset - 1.0).clamp(0.0, 1.0));

    // Shared responsive hero dimensions so hero & card stay locked in exact lockstep
    final expandedLogoSize = (screenW * 0.36).clamp(132.0, 168.0);
    final expandedTitleSize = (screenW * 0.165).clamp(58.0, 74.0);
    final taglineSize = (screenW * 0.033).clamp(12.0, 15.0);
    final heroBlockHeight =
        expandedLogoSize + 10 + expandedTitleSize + 8 + (taglineSize * 1.35);
    // True visual height on Page 0 accounts for the taller `scaleY: 1.24` title
    final page0HeroHeight =
        expandedLogoSize + 10 + (expandedTitleSize * 1.24) + 10 + (taglineSize * 1.35);

    // Page 0: center the logo + title + tagline EXACTLY in the available space
    // between the bottom of the Stories row and the top of the Reel card peek.
    final storiesBottom = topPad + 64 + 88;
    final cardRestTop = screenH - bottomPad - 216.0;
    final availableSpace = cardRestTop - storiesBottom;
    final centerLogoTop =
        (storiesBottom + (availableSpace - page0HeroHeight) / 2)
            .clamp(storiesBottom + 8.0, cardRestTop - page0HeroHeight - 16.0);
    // Page 1: top resting position right beneath the 3 action buttons
    final topRestLogoTop = topPad + 54;

    // Full framed card below the raised hero at Page 1
    final cardTopAtTopRest = topRestLogoTop + heroBlockHeight + 28.0;
    final cardTop = _pageOffset <= 1.0
        ? lerpDouble(cardRestTop, cardTopAtTopRest, moveUp)!
        : lerpDouble(cardTopAtTopRest, 0.0, dock)!;

    // Active reel index for the right-edge indicator dots (0..N-1)
    final reelIndex = (_pageOffset.round() - 2).clamp(0, _highlightClips.length - 1);

    return BlocListener<IndexCubit, IndexState>(
      listenWhen: (prev, curr) => prev.homeResetTick != curr.homeResetTick,
      listener: (context, _) {
        if (!_pageController.hasClients) return;
        _lastNavVisible = true;
        _lastNavScrollPage = 0.0;
        _pageController.animateToPage(
          0,
          duration: const Duration(milliseconds: 420),
          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        );
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Unified vertical PageView with 3 clear snap stops:
            // index 0 = Landing Hero, index 1 = Card View, index 2..N+1 = Reels clips.
            // Scrolling past the last Reel smoothly loops back to Home (index 0).
            NotificationListener<ScrollNotification>(
              onNotification: _onReelScrollNotification,
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                // Crisp 3-stop snapping: Centered Hero (0) -> Card View (1) -> Reels (2+).
                pageSnapping: true,
                physics: const ClampingScrollPhysics(),
                itemCount: _highlightClips.length + 2,
                itemBuilder: (context, index) {
                  if (index < 2) {
                    // Transparent ColoredBox hits TRUE across 100% of Home so vertical
                    // swipes anywhere (including on top of the Reel card) always scroll!
                    return const ColoredBox(color: Colors.transparent);
                  }
                  final clipOffset = index - 2;
                  final clip = _highlightClips[
                      (_previewIndex + clipOffset) % _highlightClips.length];
                  // Keep Reel 0 hidden until the morphing card fills the screen
                  // so two copies NEVER slide behind each other. Matched cacheWidth: 960
                  // + gaplessPlayback ensure a zero-blink handoff on the exact same texture!
                  if (clipOffset == 0 && dock < 0.999) {
                    return const SizedBox.expand();
                  }
                  return _FullscreenReelSlide(
                    clip: clip,
                    bottomPadding: bottomPad,
                  );
                },
              ),
            ),

            // The SINGLE continuous Story / Reel card (Positioned is a direct child of Stack!)
            // Painted BELOW `_HomeHeroOverlay` so the logo + EXCEL 2026 header transition
            // is NEVER covered by the expanding Reel card!
            if (_pageOffset < 2.0)
              AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final cardIn = Curves.easeOutCubic.transform(
                    ((_entranceController.value - 0.56) / 0.44).clamp(0.0, 1.0),
                  );
                  return Positioned(
                    left: lerpDouble(
                      ExcelSpacing.pageMargin,
                      0.0,
                      dock,
                    )!,
                    right: lerpDouble(
                      ExcelSpacing.pageMargin,
                      0.0,
                      dock,
                    )!,
                    top: cardTop + (1.0 - cardIn) * 48.0,
                    bottom: lerpDouble(
                      bottomPad + 98.0,
                      0.0,
                      dock,
                    )!,
                    child: cardIn >= 0.999
                        ? child!
                        : Opacity(opacity: cardIn, child: child),
                  );
                },
                child: _MorphingHomeReelCardBody(
                  clip: _highlightClips[_previewIndex],
                  t: dock,
                  cardFull: moveUp,
                  topPad: topPad,
                  bottomPad: bottomPad,
                  screenW: screenW,
                  screenH: screenH,
                  shadowColor: surfaces.ambientShadow,
                  onTap: () {
                    _pageController.animateToPage(
                      2,
                      duration: const Duration(milliseconds: 520),
                      curve: ExcelMotion.easeOut,
                    );
                  },
                ),
              ),

            // Persistent 3-stop morphing header (painted ON TOP of both the expanding
            // card AND fullscreen Reels so the transition is always crisp and visible):
            // - Page 0: centered logo + ultra-light condensed EXCEL 2026 + tagline.
            // - Page 1: raised to top resting spot + thick rounded tight EXCEL 2026.
            // - Page 2+: compact docked white top-left header across all Reels!
            AnimatedBuilder(
              animation: _entranceController,
              builder: (context, _) => _HomeHeroOverlay(
                entrance: _entranceController.value,
                moveUp: moveUp,
                dock: dock,
                topPadding: topPad,
                centerLogoTop: centerLogoTop,
                topRestLogoTop: topRestLogoTop,
                expandedLogoSize: expandedLogoSize,
                expandedTitleSize: expandedTitleSize,
                taglineSize: taglineSize,
                onReachUs: () => _openSheet(reachUsModal),
                onContact: () => _openSheet(contactUsModal),
                onNotifications: () {
                  showModalBottomSheet<dynamic>(
                    isScrollControlled: true,
                    useRootNavigator: true,
                    backgroundColor: Colors.transparent,
                    barrierColor: Colors.black.withValues(alpha: 0.16),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    context: context,
                    builder: (sheetCtx) => PredictiveBackWrapper(
                      onBack: () => Navigator.of(sheetCtx).pop(),
                      child: notificationsModal(sheetCtx),
                    ),
                    isDismissible: true,
                  ).then((_) {
                    if (mounted) context.read<IndexCubit>().updateIndex(0);
                  });
                },
              ),
            ),

            // Right-edge Reel indicator dots (fade in smoothly once inside Reels)
            if (_pageOffset > 1.65)
              Positioned(
                right: ExcelSpacing.md,
                top: 0,
                bottom: 0,
                child: Opacity(
                  opacity: ((_pageOffset - 1.65) / 0.35).clamp(0.0, 1.0),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_highlightClips.length, (i) {
                        final active = i == reelIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          width: 4,
                          height: active ? 20 : 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: active ? 0.95 : 0.35,
                            ),
                            borderRadius: ExcelRadius.pill,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),

            // Instagram-story-style Upcoming Events row at the top of the centered-logo
            // Home view, fading out & drifting up as you scroll up!
            // Uses real registered events when loaded; in debug mode falls back to
            // realistic sample events matching EventModel for visual testing.
            if (moveUp < 0.48)
              AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final storyIn = Curves.easeOutCubic.transform(
                    ((_entranceController.value - 0.42) / 0.38).clamp(0.0, 1.0),
                  );
                  return Positioned(
                    left: 0,
                    right: 0,
                    top: topPad + 64 - moveUp * 24.0 + (1.0 - storyIn) * 16.0,
                    child: Opacity(
                      opacity: storyIn,
                      child: child,
                    ),
                  );
                },
                child: BlocBuilder<ProfileBloc, ProfileState>(
                  builder: (context, profileState) {
                    final List<EventModel> events;
                    final Set<int> starredIds;
                    if (profileState is ProfileLoaded &&
                        profileState.profileModel.registeredEvents.isNotEmpty) {
                      events = List<EventModel>.from(
                        profileState.profileModel.registeredEvents,
                      );
                      starredIds = events.map((e) => e.id).toSet();
                    } else if (kDebugMode) {
                      events = debugPreviewUpcomingEvents();
                      starredIds = {102, 106};
                    } else {
                      return const SizedBox.shrink();
                    }
                    final now = DateTime.now();
                    events.sort((a, b) {
                      final aDone = a.datetime.difference(now).inMinutes < -180;
                      final bDone = b.datetime.difference(now).inMinutes < -180;
                      if (aDone != bDone) return aDone ? 1 : -1;
                      return a.datetime.compareTo(b.datetime);
                    });
                    final fade = (1.0 - moveUp / 0.45).clamp(0.0, 1.0);
                    return Opacity(
                      opacity: fade,
                      child: _UpcomingStoriesRow(
                        events: events,
                        starredIds: starredIds,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MorphingHomeReelCardBody extends StatelessWidget {
  final _HighlightClip clip;
  final double t;
  final double cardFull;
  final double topPad;
  final double bottomPad;
  final double screenW;
  final double screenH;
  final Color shadowColor;
  final VoidCallback onTap;

  const _MorphingHomeReelCardBody({
    required this.clip,
    required this.t,
    required this.cardFull,
    required this.topPad,
    required this.bottomPad,
    required this.screenW,
    required this.screenH,
    required this.shadowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = lerpDouble(ExcelRadius.xl, 0.0, t)!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // CRITICAL: The entire visual card (shadow, clip, photo, scrim, category pill,
        // title, subtitle, Swipe up pill) is wrapped in IgnorePointer so vertical drags
        // anywhere on the card ALWAYS pass straight through to the PageView underneath!
        IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: t < 0.95
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10 * (1 - t)),
                        blurRadius: 18 * (1 - t),
                        offset: Offset(0, 6 * (1 - t)),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 550),
                    child: Image.asset(
                      clip.image,
                      key: ValueKey(clip.image),
                      fit: BoxFit.cover,
                      width: screenW,
                      height: screenH,
                      cacheWidth: 960,
                      gaplessPlayback: true,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xEC0E0D14),
                          Color(0xBF0E0D14),
                          Color(0x4D0E0D14),
                          Colors.transparent,
                          Color(0xCC0E0D14),
                        ],
                        stops: [0.0, 0.28, 0.48, 0.68, 1.0],
                      ),
                    ),
                  ),
                  // Top event pill + title + 2-line description.
                  // Title & description stay hidden on the tiny Page 0 peek (so nothing overlaps!)
                  // and fade in cleanly as the card rises to full size on Page 1, then fade out
                  // before the bottom Reel caption takes over on Page 2.
                  if (t < 0.55)
                    Positioned(
                      left: ExcelSpacing.md + 4,
                      right: ExcelSpacing.md + 4,
                      top: ExcelSpacing.md + 4,
                      child: Opacity(
                        opacity: (1.0 - (t / 0.48)).clamp(0.0, 1.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.68),
                                borderRadius: ExcelRadius.pill,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                clip.category,
                                style: ExcelTypography.labelSm(
                                  color: Colors.white,
                                ).copyWith(fontSize: 11),
                              ),
                            ),
                            if (cardFull > 0.35) ...[
                              const SizedBox(height: 10),
                              Opacity(
                                opacity: ((cardFull - 0.35) / 0.50).clamp(0.0, 1.0),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 350),
                                  child: Align(
                                    key: ValueKey(clip.title),
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          clip.title,
                                          style: ExcelTypography.headlineMd(
                                            color: Colors.white,
                                          ).copyWith(
                                            shadows: const [
                                              Shadow(
                                                color: Color(0x99000000),
                                                blurRadius: 10,
                                                offset: Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          clip.subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: ExcelTypography.bodySm(
                                            color: Colors.white.withValues(alpha: 0.94),
                                          ).copyWith(
                                            shadows: const [
                                              Shadow(
                                                color: Color(0x99000000),
                                                blurRadius: 8,
                                                offset: Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  // Bottom Reel caption (matches `_FullscreenReelSlide` pixel-for-pixel so
                  // the handoff at page 2.0 has ZERO jump from top to bottom!)
                  if (t > 0.40)
                    Positioned(
                      left: ExcelSpacing.lg,
                      right: ExcelSpacing.md,
                      bottom: bottomPad + ExcelSpacing.xl + 12,
                      child: Opacity(
                        opacity: ((t - 0.40) / 0.50).clamp(0.0, 1.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    clip.title,
                                    style: ExcelTypography.headlineMd(
                                      color: Colors.white,
                                    ).copyWith(
                                      shadows: const [
                                        Shadow(
                                          color: Color(0xAA000000),
                                          blurRadius: 10,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    clip.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ExcelTypography.bodySm(
                                      color: Colors.white.withValues(alpha: 0.90),
                                    ).copyWith(
                                      shadows: const [
                                        Shadow(
                                          color: Color(0xAA000000),
                                          blurRadius: 8,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: ExcelSpacing.md),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.62),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  width: 0.8,
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.favorite_border_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Bottom swipe-up hint pill
                  if (t < 0.85)
                    Positioned(
                      left: ExcelSpacing.md + 4,
                      bottom: ExcelSpacing.md + 4,
                      child: Opacity(
                        opacity: (1.0 - t / 0.85).clamp(0.0, 1.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: ExcelRadius.pill,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Swipe up',
                                style: ExcelTypography.labelSm(
                                  color: Colors.white,
                                ).copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // ONLY the bottom-right `Play` pill accepts taps; everything else passes straight through!
        if (t < 0.85)
          Positioned(
            right: ExcelSpacing.md + 4,
            bottom: ExcelSpacing.md + 4,
            child: Opacity(
              opacity: (1.0 - t / 0.85).clamp(0.0, 1.0),
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: ExcelRadius.pill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF1C1B22),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Play',
                        style: ExcelTypography.labelMd(
                          color: const Color(0xFF1C1B22),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeHeroOverlay extends StatelessWidget {
  final double entrance;
  final double moveUp;
  final double dock;
  final double topPadding;
  final double centerLogoTop;
  final double topRestLogoTop;
  final double expandedLogoSize;
  final double expandedTitleSize;
  final double taglineSize;
  final VoidCallback onReachUs;
  final VoidCallback onContact;
  final VoidCallback onNotifications;

  const _HomeHeroOverlay({
    this.entrance = 1.0,
    required this.moveUp,
    required this.dock,
    required this.topPadding,
    required this.centerLogoTop,
    required this.topRestLogoTop,
    required this.expandedLogoSize,
    required this.expandedTitleSize,
    required this.taglineSize,
    required this.onReachUs,
    required this.onContact,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final screenW = MediaQuery.sizeOf(context).width;

    // Slow calm 2.8s staggered entrance (blur -> crisp unblur + fade in):
    final logoIn = Curves.easeOutCubic.transform((entrance / 0.50).clamp(0.0, 1.0));
    final titleIn = Curves.easeOutCubic.transform(((entrance - 0.18) / 0.50).clamp(0.0, 1.0));
    final actionsIn = Curves.easeOutCubic.transform(((entrance - 0.26) / 0.40).clamp(0.0, 1.0));
    final logoBlur = (1.0 - logoIn) * 16.0;
    final titleBlur = (1.0 - titleIn) * 14.0;

    // Midline of the 40x40 right-side action buttons
    final barCenterY = topPadding + 10 + 20;

    // Phase 1 (`moveUp`): Logo + title + tagline move straight UP while staying
    // centered and full size.
    // Phase 2 (`dock`): Only AFTER reaching `topRestLogoTop` do they shrink,
    // morph font axes, glide to top-left, and turn crisp white over Reels.
    final logoSize = lerpDouble(expandedLogoSize, 32, dock)!;
    final logoLeft =
        lerpDouble((screenW - logoSize) / 2, ExcelSpacing.pageMargin, dock)!;
    final logoTop = dock <= 0.0
        ? lerpDouble(centerLogoTop, topRestLogoTop, moveUp)!
        : lerpDouble(topRestLogoTop, barCenterY - 16, dock)!;

    // Dramatic 5-axis variable-font morph (Google Sans Flex):
    // - Page 0: Tall, razor-thin, upright editorial (`wght: 200, wdth: 48, ROND: 0, slnt: 0, opsz: 144`).
    // - Page 1: VERY chunky, wide, rounded, kinetic forward slant (`wght: 950, wdth: 126, ROND: 100, slnt: -8.5, opsz: 18`).
    // - Page 2: Crisp ultra-bold slightly slanted docked header (`wght: 960, wdth: 112, ROND: 100, slnt: -5.0, opsz: 22`).
    final titleFontSize = lerpDouble(expandedTitleSize, 22, dock)!;
    final titleWght = dock <= 0.0
        ? lerpDouble(200, 950, moveUp)!
        : lerpDouble(950, 960, dock)!;
    final titleWdth = dock <= 0.0
        ? lerpDouble(48, 126, moveUp)!
        : lerpDouble(126, 112, dock)!;
    final titleScaleY = dock <= 0.0
        ? lerpDouble(1.24, 1.0, moveUp)!
        : 1.0;
    final titleRond = dock <= 0.0
        ? lerpDouble(0, 100, moveUp)!
        : 100.0;
    final titleSlnt = dock <= 0.0
        ? lerpDouble(0.0, -8.5, moveUp)!
        : lerpDouble(-8.5, -5.0, dock)!;
    final titleOpsz = dock <= 0.0
        ? lerpDouble(144.0, 18.0, moveUp)!
        : lerpDouble(18.0, 22.0, dock)!;
    final titleLetterSpacing = dock <= 0.0
        ? lerpDouble(3.6, -2.0, moveUp)!
        : lerpDouble(-2.0, -1.4, dock)!;

    final colorBlend = (dock / 0.55).clamp(0.0, 1.0);
    final titleColor = Color.lerp(
      scheme.onSurface,
      Colors.white,
      colorBlend,
    )!;
    final actionSurface = Color.lerp(
      surfaces.glassNavBackground,
      Colors.black.withValues(alpha: 0.56),
      colorBlend,
    )!;
    final actionBorder = Color.lerp(
      surfaces.glassNavBorder,
      Colors.white.withValues(alpha: 0.22),
      colorBlend,
    )!;
    final actionIconColor = Color.lerp(
      scheme.onSurface,
      Colors.white,
      colorBlend,
    )!;

    final titleStyle = ExcelTypography.flex(
      fontSize: titleFontSize,
      wght: titleWght,
      wdth: titleWdth,
      rond: titleRond,
      slnt: titleSlnt,
      opsz: titleOpsz,
      height: 1.0,
      letterSpacing: titleLetterSpacing,
      color: titleColor,
    );

    final unDockedTitleTop = logoTop + expandedLogoSize + 10;
    // Align exact vertical midline of `EXCEL 2026` with the 32px logo / 40px action row
    final titleTop = dock <= 0.0
        ? unDockedTitleTop
        : lerpDouble(
            topRestLogoTop + expandedLogoSize + 10,
            barCenterY - 8.5,
            dock,
          )!;
    final titleLeftPad = lerpDouble(0, ExcelSpacing.pageMargin + 40, dock)!;
    final titleAlignment = Alignment.lerp(
      Alignment.topCenter,
      Alignment.topLeft,
      dock,
    )!;

    // Tagline moves up with the hero in Phase 1, staying cleanly below the taller
    // scaled title, then fades out smoothly in Phase 2.
    final taglineTop =
        titleTop + titleFontSize * titleScaleY + lerpDouble(10, 4, dock)!;
    final taglineOpacity = (1.0 - (dock / 0.45)).clamp(0.0, 1.0);

    // CRITICAL: Positioned strictly at the top — NEVER covers the Reels area below,
    // so every single swipe and double-tap on Reels works 100% natively!
    return Stack(
      fit: StackFit.expand,
      children: [
        // Stronger top scrim inside Reels so sticky white header & actions stay legible
        if (dock > 0.05)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: topPadding + 96,
            child: IgnorePointer(
              child: Opacity(
                opacity: (dock / 0.65).clamp(0.0, 1.0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xD90E0D14),
                        Color(0x880E0D14),
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Top-left Website button (opens excelmec.org); fades out cleanly as
        // the Excel 2026 logo glides into this exact spot when docking over Reels.
        if (dock < 0.6)
          Positioned(
            left: ExcelSpacing.pageMargin,
            top: topPadding + 10 - (1.0 - actionsIn) * 12.0,
            child: IgnorePointer(
              ignoring: dock > 0.35,
              child: Opacity(
                opacity: actionsIn * (1.0 - dock / 0.55).clamp(0.0, 1.0),
                child: _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedGlobe02,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  onTap: () => launchUrl(Uri.parse('https://excelmec.org')),
                ),
              ),
            ),
          ),

        Positioned(
          right: ExcelSpacing.pageMargin,
          top: topPadding + 10 - (1.0 - actionsIn) * 12.0,
          child: Opacity(
            opacity: actionsIn,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniFrostedIconButton(
                  icon: Theme.of(context).brightness == Brightness.dark
                      ? HugeIcons.strokeRoundedSun03
                      : HugeIcons.strokeRoundedMoon02,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.read<ThemeCubit>().toggle();
                  },
                ),
                const SizedBox(width: 8),
                _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedLocation01,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  onTap: onReachUs,
                ),
                const SizedBox(width: 8),
                _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedCall,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  onTap: onContact,
                ),
                const SizedBox(width: 8),
                _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedNotification03,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  showBadge: false,
                  onTap: onNotifications,
                ),
              ],
            ),
          ),
        ),

        Positioned(
          left: logoLeft,
          top: logoTop + (1.0 - logoIn) * 18.0,
          child: IgnorePointer(
            child: Transform.scale(
              scale: 0.90 + 0.10 * logoIn,
              child: Builder(
                builder: (context) {
                  // Phase A (0.00 -> 0.45): exact real PNG silhouette shimmers in.
                  // Phase B (0.36 -> 0.62): full-color glossy logo crossfades in cleanly!
                  final sweepT =
                      Curves.easeInOut.transform((entrance / 0.45).clamp(0.0, 1.0));
                  final realColorT = Curves.easeOutCubic
                      .transform(((entrance - 0.36) / 0.26).clamp(0.0, 1.0));
                  final ghostOpacity = (1.0 - realColorT).clamp(0.0, 1.0);

                  final realMark = logoBlur > 0.25
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: logoBlur * 0.60,
                            sigmaY: logoBlur * 0.60,
                          ),
                          child: _Excel2026Mark(
                            size: logoSize,
                            whiteBlend: colorBlend,
                          ),
                        )
                      : _Excel2026Mark(
                          size: logoSize,
                          whiteBlend: colorBlend,
                        );

                  if (ghostOpacity <= 0.01) {
                    return realMark;
                  }

                  final silhouette = Image.asset(
                    'assets/logos/excel_2026_silhouette.png',
                    width: logoSize,
                    height: logoSize,
                    fit: BoxFit.contain,
                    color: scheme.primary,
                    colorBlendMode: BlendMode.srcIn,
                  );

                  final edge = -0.25 + 1.50 * sweepT;
                  return SizedBox.square(
                    dimension: logoSize,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: ghostOpacity,
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: const [
                                Colors.white,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: [
                                0.0,
                                (edge - 0.14).clamp(0.0, 1.0),
                                (edge + 0.14).clamp(0.0, 1.0),
                              ],
                            ).createShader(bounds),
                            child: silhouette,
                          ),
                        ),
                        Opacity(
                          opacity: realColorT,
                          child: realMark,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        Positioned(
          left: titleLeftPad,
          right: 0,
          top: titleTop + (1.0 - titleIn) * 20.0,
          child: IgnorePointer(
            child: Opacity(
              opacity: titleIn,
              child: Align(
                alignment: titleAlignment,
                child: Transform.scale(
                  scaleX: 1.0,
                  scaleY: titleScaleY,
                  alignment: Alignment.topCenter,
                  child: titleBlur > 0.25
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: titleBlur,
                            sigmaY: titleBlur,
                          ),
                          child: Text(
                            'EXCEL 2026',
                            maxLines: 1,
                            textHeightBehavior: const TextHeightBehavior(
                              applyHeightToFirstAscent: false,
                              applyHeightToLastDescent: false,
                            ),
                            style: titleStyle,
                          ),
                        )
                      : Text(
                          'EXCEL 2026',
                          maxLines: 1,
                          textHeightBehavior: const TextHeightBehavior(
                            applyHeightToFirstAscent: false,
                            applyHeightToLastDescent: false,
                          ),
                          style: titleStyle,
                        ),
                ),
              ),
            ),
          ),
        ),

        if (taglineOpacity > 0.01)
          Positioned(
            left: 0,
            right: 0,
            top: taglineTop + (1.0 - titleIn) * 24.0,
            child: IgnorePointer(
              child: Opacity(
                opacity: taglineOpacity * titleIn,
                child: Text(
                  'INSPIRE  •  INNOVATE  •  ENGINEER',
                  textAlign: TextAlign.center,
                  style: ExcelTypography.flex(
                    fontSize: taglineSize,
                    wght: 600,
                    wdth: 108,
                    rond: 30,
                    letterSpacing: 1.8,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.84),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FullscreenReelSlide extends StatefulWidget {
  final _HighlightClip clip;
  final double bottomPadding;

  const _FullscreenReelSlide({
    required this.clip,
    required this.bottomPadding,
  });

  @override
  State<_FullscreenReelSlide> createState() => _FullscreenReelSlideState();
}

class _FullscreenReelSlideState extends State<_FullscreenReelSlide>
    with TickerProviderStateMixin {
  bool _isLiked = false;
  Offset? _burstPosition;
  late final AnimationController _heartBurstController;
  late final AnimationController _kenBurnsController;

  @override
  void initState() {
    super.initState();
    _heartBurstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _burstPosition = null);
        }
      });
    _kenBurnsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _kenBurnsController.dispose();
    _heartBurstController.dispose();
    super.dispose();
  }

  void _onDoubleTapDown(TapDownDetails details) {
    setState(() {
      _isLiked = true;
      _burstPosition = details.localPosition;
    });
    _heartBurstController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    return RepaintBoundary(
      child: GestureDetector(
      onDoubleTapDown: _onDoubleTapDown,
      onDoubleTap: () {},
      child: ColoredBox(
        color: const Color(0xFF0E0D14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle continuous Ken Burns drift/zoom isolated in RepaintBoundary
            // so scaling the photo never repaints the scrim, dots, or caption.
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _kenBurnsController,
                builder: (context, child) {
                  final t = Curves.easeInOutSine.transform(_kenBurnsController.value);
                  final scale = 1.0 + 0.075 * t;
                  final dx = -8.0 + 16.0 * t;
                  final dy = 6.0 - 12.0 * t;
                  return Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: Image.asset(
                  widget.clip.image,
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                  gaplessPlayback: true,
                ),
              ),
            ),
            // Smooth multi-band progressive blur on TOP (behind sticky white header)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: MediaQuery.paddingOf(context).top + 116,
              child: const _ProgressiveBlurEdge(fromTop: true),
            ),
            // Smooth multi-band progressive blur on BOTTOM (behind title, desc & like)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: screenH * 0.38,
              child: const _ProgressiveBlurEdge(fromTop: false),
            ),

          // Double-tap heart burst animation
          if (_burstPosition != null)
            Positioned(
              left: _burstPosition!.dx - 48,
              top: _burstPosition!.dy - 48,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _heartBurstController,
                  builder: (context, child) {
                    final v = _heartBurstController.value;
                    final scale = v < 0.35
                        ? Curves.easeOut.transform(v / 0.35) * 1.15
                        : 1.15 - ((v - 0.35) / 0.65) * 0.2;
                    final opacity = v < 0.55 ? 1.0 : (1.0 - (v - 0.55) / 0.45);
                    return Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.scale(scale: scale, child: child),
                    );
                  },
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 96,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Bottom caption (title + description) and right-side like button
          // share ONE Row with CrossAxisAlignment.end so their bottoms always align,
          // and glide up cleanly above the floating nav dock whenever it appears!
          AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: ExcelMotion.easeOut,
            left: ExcelSpacing.lg,
            right: ExcelSpacing.md,
            bottom: widget.bottomPadding +
                (context.select<IndexCubit, bool>(
                  (cubit) => cubit.state.isNavBarVisible,
                )
                    ? 102.0
                    : ExcelSpacing.xl + 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.clip.title,
                        style: ExcelTypography.headlineMd(color: Colors.white).copyWith(
                          shadows: const [
                            Shadow(
                              color: Color(0xAA000000),
                              blurRadius: 10,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.clip.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ExcelTypography.bodySm(
                          color: Colors.white.withValues(alpha: 0.90),
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              color: Color(0xAA000000),
                              blurRadius: 8,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ExcelSpacing.md),
                GestureDetector(
                  onTap: () => setState(() => _isLiked = !_isLiked),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.62),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                        width: 0.8,
                      ),
                    ),
                    child: Center(
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 220),
                        curve: ExcelMotion.easeOut,
                        scale: _isLiked ? 1.14 : 1.0,
                        child: Icon(
                          _isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _isLiked ? const Color(0xFFFF4D82) : Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}

/// Fast 120fps multi-stop gradient edge scrim for Reels (zero offscreen
/// `ShaderMask` / `BackdropFilter` passes so mid/low-end Android stays silky).
class _ProgressiveBlurEdge extends StatelessWidget {
  final bool fromTop;

  const _ProgressiveBlurEdge({required this.fromTop});

  @override
  Widget build(BuildContext context) {
    final begin = fromTop ? Alignment.bottomCenter : Alignment.topCenter;
    final end = fromTop ? Alignment.topCenter : Alignment.bottomCenter;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: fromTop
                ? const [
                    Colors.transparent,
                    Color(0x400E0D14),
                    Color(0x9E0E0D14),
                    Color(0xDB0E0D14),
                  ]
                : const [
                    Colors.transparent,
                    Color(0x450E0D14),
                    Color(0xAD0E0D14),
                    Color(0xE60E0D14),
                  ],
            stops: const [0.0, 0.36, 0.72, 1.0],
          ),
        ),
      ),
    );
  }
}

class _MiniFrostedIconButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color surfaceColor;
  final Color borderColor;
  final Color iconColor;
  final bool showBadge;
  final VoidCallback onTap;

  const _MiniFrostedIconButton({
    required this.icon,
    required this.surfaceColor,
    this.borderColor = Colors.transparent,
    required this.iconColor,
    this.showBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Material(
              color: surfaceColor,
              shape: CircleBorder(
                side: BorderSide(color: borderColor, width: 0.9),
              ),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: HugeIcon(
                      icon: icon,
                      color: iconColor,
                      size: 19,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showBadge)
          Positioned(
            top: 2,
            right: 2,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: ExcelColors.brandCoral,
              ),
            ),
          ),
      ],
    );
  }
}

/// Instagram-story-style horizontal row of scheduled upcoming events, sorted
/// chronologically with finished events moved to the end (like watched stories).
/// Starred/registered events get an Instagram-style green ring.
class _UpcomingStoriesRow extends StatelessWidget {
  final List<EventModel> events;
  final Set<int> starredIds;

  const _UpcomingStoriesRow({
    required this.events,
    this.starredIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final now = DateTime.now();

    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: ExcelSpacing.pageMargin),
        itemCount: events.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final event = events[index];
          final diff = event.datetime.difference(now);
          final isFinished = diff.inMinutes < -180;
          final isLive = !isFinished && diff.inMinutes <= 90;
          final isStarred = starredIds.contains(event.id);
          final shortLabel = event.name.length > 10
              ? '${event.name.substring(0, 9).trimRight()}…'
              : event.name;

          final Gradient ringGradient;
          if (isFinished) {
            ringGradient = LinearGradient(
              colors: [
                scheme.onSurfaceVariant.withValues(alpha: 0.28),
                scheme.onSurfaceVariant.withValues(alpha: 0.20),
              ],
            );
          } else if (isStarred) {
            ringGradient = const LinearGradient(
              colors: [
                Color(0xFF22C55E),
                Color(0xFF16A34A),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          } else if (isLive) {
            ringGradient = const LinearGradient(
              colors: [
                ExcelColors.brandCoral,
                ExcelColors.brandMagenta,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          } else {
            ringGradient = LinearGradient(
              colors: [
                scheme.primary.withValues(alpha: 0.72),
                ExcelColors.brandCoral.withValues(alpha: 0.55),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          }

          return GestureDetector(
            onTap: () {
              Navigator.of(context, rootNavigator: true).push(
                PageRouteBuilder<void>(
                  opaque: false,
                  transitionDuration: const Duration(milliseconds: 420),
                  reverseTransitionDuration: const Duration(milliseconds: 420),
                  pageBuilder: (_, animation, __) => EventDetailScreen(
                    eventId: event.id,
                    previewEvent: event,
                    routeAnimation: animation,
                  ),
                  transitionsBuilder: (_, __, ___, child) => child,
                ),
              );
            },
            child: SizedBox(
              width: 66,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        padding: const EdgeInsets.all(2.4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: ringGradient,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.surface,
                          ),
                          child: ClipOval(
                            child: Opacity(
                              opacity: isFinished ? 0.54 : 1.0,
                              child: event.icon.startsWith('assets/')
                                  ? Image.asset(
                                      event.icon,
                                      fit: BoxFit.cover,
                                      cacheWidth: 160,
                                    )
                                  : event.icon.isNotEmpty
                                      ? Image.network(
                                          event.icon,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _StoryMonogram(name: event.name),
                                        )
                                      : _StoryMonogram(name: event.name),
                            ),
                          ),
                        ),
                      ),
                      if (isLive || (!isFinished && index == 0))
                        Positioned(
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isStarred
                                  ? const Color(0xFF16A34A)
                                  : ExcelColors.brandCoral,
                              borderRadius: ExcelRadius.pill,
                              border: Border.all(
                                color: scheme.surface,
                                width: 1.4,
                              ),
                            ),
                            child: Text(
                              isLive ? 'Live' : 'Next',
                              style: const TextStyle(
                                fontFamily: 'GoogleSansFlex',
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    shortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.labelSm(
                      color: isFinished
                          ? scheme.onSurfaceVariant.withValues(alpha: 0.62)
                          : scheme.onSurface.withValues(alpha: 0.88),
                    ).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryMonogram extends StatelessWidget {
  final String name;

  const _StoryMonogram({required this.name});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'E';
    return Container(
      color: context.excelColors.primaryContainer,
      child: Center(
        child: Text(
          letter,
          style: ExcelTypography.titleMd(
            color: context.excelColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Realistic debug-only preview events matching the exact `EventModel` schema
/// so the Instagram-story upcoming row can be tested while signed out.
List<EventModel> debugPreviewUpcomingEvents() {
  final now = DateTime.now();
  final d1 = DateTime(now.year, now.month, now.day);
  final d2 = d1.add(const Duration(days: 1));
  final d3 = d1.add(const Duration(days: 2));

  EventModel make({
    required int id,
    required String name,
    required String icon,
    required String type,
    required String category,
    required String venue,
    required int day,
    required DateTime at,
    int? prize,
    bool reg = true,
    bool team = false,
    String about = '',
  }) =>
      EventModel(
        id: id,
        name: name,
        icon: icon,
        eventType: type,
        category: category,
        venue: venue,
        needRegistration: reg,
        day: day,
        datetime: at,
        prizeMoney: prize,
        about: about,
        eventHead1Id: null,
        eventHead1: null,
        isTeam: team,
        eventHead2Id: null,
        eventHead2: null,
      );

  return [
    // ── Day 1 (9 events) ──
    make(id: 101, name: 'Remap 2.0', icon: 'assets/images/remap.png', type: 'talk', category: 'Flagship', venue: 'Main Auditorium, MEC', day: 1, at: now.add(const Duration(minutes: 20)), about: 'Hardware demos and live keynote drops.'),
    make(id: 102, name: 'CyberQuest', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CCF Lab, MEC Kochi', day: 1, at: now.add(const Duration(hours: 1, minutes: 30)), prize: 15000, team: true, about: 'Fast-paced Jeopardy CTF battle.'),
    make(id: 103, name: 'Decode Die', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'EC Block, Room 302', day: 1, at: now.add(const Duration(hours: 3)), prize: 8000, team: true, about: 'Chip architecture reverse-engineering challenge.'),
    make(id: 108, name: 'TinyML Lab', icon: 'assets/images/lol.png', type: 'workshop', category: 'Workshops', venue: 'SDPK Hall, 2nd Floor', day: 1, at: d1.add(const Duration(hours: 10, minutes: 30)), about: 'Deploy neural nets directly on microcontrollers.'),
    make(id: 109, name: 'Pixel Craft', icon: 'assets/images/blindinglights.png', type: 'workshop', category: 'Workshops', venue: 'Design Studio A', day: 1, at: d1.add(const Duration(hours: 13, minutes: 0)), about: 'Hands-on kinetic typography and shaders.'),
    make(id: 110, name: 'Code Sprint', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CS Lab 1', day: 1, at: d1.add(const Duration(hours: 14, minutes: 30)), prize: 12000, team: true, about: 'Timed algorithmic problem-solving showdown.'),
    make(id: 111, name: 'AI Ethics', icon: 'assets/images/remap.png', type: 'talk', category: 'Talks', venue: 'Seminar Hall C', day: 1, at: d1.add(const Duration(hours: 16, minutes: 0)), reg: false, about: 'Panel on responsible frontier AI systems.'),
    make(id: 112, name: 'Laser Night', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 1, at: d1.add(const Duration(hours: 19, minutes: 0)), reg: false, about: 'Opening laser and synthwave showcase.'),
    // Finished sample event (renders at the end of Home stories with watched ring)
    make(id: 107, name: 'Inaugural', icon: 'assets/images/bts.png', type: 'talk', category: 'General', venue: 'Main Auditorium, MEC', day: 1, at: now.subtract(const Duration(hours: 5)), reg: false, about: 'Opening ceremony of Excel 2026.'),

    // ── Day 2 (8 events) ──
    make(id: 113, name: 'RoboWars', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'Main Courtyard', day: 2, at: d2.add(const Duration(hours: 9, minutes: 30)), prize: 25000, team: true, about: 'Heavyweight combat robotics arena.'),
    make(id: 104, name: 'Logo Talk', icon: 'assets/images/lol.png', type: 'workshop', category: 'Workshops', venue: 'Seminar Hall B', day: 2, at: d2.add(const Duration(hours: 11, minutes: 0)), about: 'Inside the Excel 2026 Multiverse identity.'),
    make(id: 114, name: 'Cloud Native', icon: 'assets/images/cyberquest.png', type: 'workshop', category: 'Workshops', venue: 'CCF Lab 2', day: 2, at: d2.add(const Duration(hours: 12, minutes: 30)), about: 'Zero-downtime Kubernetes workshop.'),
    make(id: 115, name: 'Quiz Bowl', icon: 'assets/images/remap.png', type: 'competition', category: 'Non-Tech', venue: 'Auditorium Annex', day: 2, at: d2.add(const Duration(hours: 14, minutes: 0)), prize: 6000, team: true, about: 'Rapid-fire tech & pop-culture quiz.'),
    make(id: 116, name: 'Drone Dash', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'MEC Ground', day: 2, at: d2.add(const Duration(hours: 15, minutes: 30)), prize: 18000, team: true, about: 'High-speed FPV obstacle course.'),
    make(id: 117, name: 'Founder Fire', icon: 'assets/images/lol.png', type: 'talk', category: 'Talks', venue: 'Innovation Hub', day: 2, at: d2.add(const Duration(hours: 16, minutes: 45)), reg: false, about: 'Stories from alumni startup founders.'),
    make(id: 118, name: 'Indie Jam', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Amphitheatre', day: 2, at: d2.add(const Duration(hours: 18, minutes: 15)), reg: false, about: 'Acoustic sunset session.'),
    make(id: 105, name: 'Blinding', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 2, at: d2.add(const Duration(hours: 20, minutes: 0)), reg: false, about: 'Night concert and laser showcase.'),

    // ── Day 3 (7 events) ──
    make(id: 119, name: 'UX Jam', icon: 'assets/images/lol.png', type: 'competition', category: 'Non-Tech', venue: 'Design Studio B', day: 3, at: d3.add(const Duration(hours: 9, minutes: 0)), prize: 10000, team: true, about: '3-hour product critique and redesign sprint.'),
    make(id: 106, name: 'HackMEC', icon: 'assets/images/multiverse_bg_light.jpg', type: 'competition', category: 'CS-Tech', venue: 'Innovation Hub', day: 3, at: d3.add(const Duration(hours: 10, minutes: 30)), prize: 50000, team: true, about: '24-hour product build sprint.'),
    make(id: 120, name: 'CTF Finals', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CS Seminar Hall', day: 3, at: d3.add(const Duration(hours: 12, minutes: 0)), prize: 20000, team: true, about: 'Live attack-defense security finale.'),
    make(id: 121, name: 'Game Forge', icon: 'assets/images/bts.png', type: 'workshop', category: 'Workshops', venue: 'EC Lab 3', day: 3, at: d3.add(const Duration(hours: 13, minutes: 30)), about: 'Build a playable 2D platformer in 2 hours.'),
    make(id: 122, name: 'Debate Arena', icon: 'assets/images/remap.png', type: 'competition', category: 'Non-Tech', venue: 'Mini Auditorium', day: 3, at: d3.add(const Duration(hours: 15, minutes: 0)), prize: 5000, about: 'Parliamentary style tech policy debate.'),
    make(id: 123, name: 'Keynote X', icon: 'assets/images/multiverse_bg_light.jpg', type: 'talk', category: 'Talks', venue: 'Main Auditorium, MEC', day: 3, at: d3.add(const Duration(hours: 16, minutes: 30)), reg: false, about: 'Closing keynote on future engineering.'),
    make(id: 124, name: 'Closing Night', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 3, at: d3.add(const Duration(hours: 18, minutes: 30)), reg: false, about: 'Awards, fireworks, and finale concert.'),
  ];
}

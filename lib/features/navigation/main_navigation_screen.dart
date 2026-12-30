import 'dart:async';

import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/calendar/view/calendar_screen.dart';
import 'package:excelapp2025/features/discover/view/discover_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/home_content.dart';
import 'package:excelapp2025/features/home/widgets/excel_legacy_overlay.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  final Set<int> _visitedTabs = {0};
  final GlobalKey _excelButtonKey = GlobalKey();
  int _currentIndex = 0;
  bool _prebaked = false;
  late final PageController _pageController;
  late final AnimationController _dockEntrance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prebaked) {
      _prebaked = true;
      unawaited(ExcelBackgroundCache.prebake(context));
    }
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _dockEntrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..forward();

    // Staggered idle pre-warming pushed well past Home's entrance (and skipped
    // entirely on lite tier) so it never competes for GPU during the first frames.
    if (!DevicePerfService.instance.isLite) {
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted && !_visitedTabs.contains(1)) {
          setState(() => _visitedTabs.add(1));
        }
      });
      Future.delayed(const Duration(milliseconds: 2400), () {
        if (mounted && !_visitedTabs.contains(2)) {
          setState(() => _visitedTabs.add(2));
        }
      });
      Future.delayed(const Duration(milliseconds: 3000), () {
        if (mounted && !_visitedTabs.contains(3)) {
          setState(() => _visitedTabs.add(3));
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _dockEntrance.dispose();
    super.dispose();
  }

  Widget _buildTab(int index) {
    if (!_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    final Widget tab;
    switch (index) {
      case 0:
        tab = const HomeContent();
      case 1:
        tab = const DiscoverScreen();
      case 2:
        tab = const CalendarScreen();
      case 3:
        tab = const ProfileScreen();
      default:
        return const SizedBox.shrink();
    }
    // Off-screen tabs cannot tick animations, loaders, or marquees.
    return TickerMode(
      enabled: _currentIndex == index,
      child: RepaintBoundary(child: tab),
    );
  }

  static const List<_NavDestination> _destinations = [
    _NavDestination(label: 'Home', kind: _NavIconKind.home),
    _NavDestination(label: 'Explore', kind: _NavIconKind.explore),
    _NavDestination(label: 'Schedule', kind: _NavIconKind.schedule),
    _NavDestination(label: 'You', kind: _NavIconKind.you),
  ];

  void _openAboutExcel() {
    final size = MediaQuery.sizeOf(context);
    Offset origin = Offset(size.width - 54, size.height - 54);
    final box =
        _excelButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      origin = box.localToGlobal(box.size.center(Offset.zero));
    }
    showExcelLegacyOverlay(context, origin: origin);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    // System back from the Reels player, Card View, or any of the 4 tabs
    // returns to the Home landing first; only a back press on Home exits.
    return BlocSelector<IndexCubit, IndexState, bool>(
      selector: (s) => s.navBarIndex == 0 && !s.isReelsMode && !s.isHomeSubPage,
      builder: (context, isAtHomeLanding) => PopScope(
        canPop: isAtHomeLanding,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          final cubit = context.read<IndexCubit>();
          // Clear any stale "child handled" flag from an earlier back event
          // before letting inner tab PopScopes mark the current one.
          cubit.resetBackHandledByChild();
          // Inner tab PopScopes (search dismissal) receive the same back event
          // synchronously; a microtask checks the outcome without waiting for
          // a full frame, so back never feels stuck on any tab.
          Future.microtask(() {
            if (!mounted) return;
            if (cubit.consumeBackHandledByChild()) return;
            FocusManager.instance.primaryFocus?.unfocus();
            cubit.requestHomeReset();
          });
        },
        child: BlocListener<IndexCubit, IndexState>(
          listenWhen: (prev, curr) => prev.navBarIndex != curr.navBarIndex,
          listener: (context, state) {
            // Always dismiss keyboard when switching tabs so it never leaks across pages!
            FocusManager.instance.primaryFocus?.unfocus();
            if (!_visitedTabs.contains(state.navBarIndex) ||
                _currentIndex != state.navBarIndex) {
              setState(() {
                _visitedTabs.add(state.navBarIndex);
                _currentIndex = state.navBarIndex;
              });
            }
            if (_pageController.hasClients &&
                (_pageController.page?.round() ?? -1) != state.navBarIndex) {
              _pageController.animateToPage(
                state.navBarIndex,
                duration: const Duration(milliseconds: 340),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              );
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              extendBody: true,
              backgroundColor: Theme.of(context).colorScheme.surface,
              body: ExcelAmbientBackground(
                child: Stack(
                  children: [
                    PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      pageSnapping: true,
                      onPageChanged: (index) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        if (!_visitedTabs.contains(index) ||
                            _currentIndex != index) {
                          setState(() {
                            _visitedTabs.add(index);
                            _currentIndex = index;
                          });
                        }
                        final cubit = context.read<IndexCubit>();
                        if (index != cubit.state.navBarIndex) {
                          cubit.updateNavIndex(index);
                        }
                      },
                      children: List.generate(4, _buildTab),
                    ),
                    AnimatedBuilder(
                      animation: _dockEntrance,
                      builder: (context, child) {
                        final enter = Curves.easeOutCubic.transform(
                          ((_dockEntrance.value - 0.18) / 0.82).clamp(0.0, 1.0),
                        );
                        if (enter >= 0.999) return child!;
                        return Transform.translate(
                          offset: Offset(0, (1.0 - enter) * 68.0),
                          child: Opacity(opacity: enter, child: child),
                        );
                      },
                      child: RepaintBoundary(
                        child: BlocBuilder<IndexCubit, IndexState>(
                          buildWhen: (prev, curr) =>
                              prev.navBarIndex != curr.navBarIndex ||
                              prev.isNavBarVisible != curr.isNavBarVisible ||
                              prev.isReelsMode != curr.isReelsMode,
                          builder: (context, state) => _FloatingFrostedNavDock(
                            selectedIndex: state.navBarIndex,
                            isVisible: state.isNavBarVisible,
                            monochrome:
                                state.navBarIndex == 0 && state.isReelsMode,
                            excelButtonKey: _excelButtonKey,
                            destinations: _destinations,
                            onSelected: (index) {
                              if (index == 0 && state.navBarIndex == 0) {
                                context.read<IndexCubit>().requestHomeReset();
                                return;
                              }
                              if ((index == 1 && state.navBarIndex == 1) ||
                                  (index == 2 && state.navBarIndex == 2) ||
                                  (index == 3 && state.navBarIndex == 3)) {
                                context
                                    .read<IndexCubit>()
                                    .requestExploreSearchFocus();
                                return;
                              }
                              setState(() {
                                _visitedTabs.add(index);
                                _currentIndex = index;
                              });
                              context.read<IndexCubit>().updateNavIndex(index);
                            },
                            onExcelTap: _openAboutExcel,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _NavIconKind { home, explore, schedule, you }

class _NavDestination {
  final String label;
  final _NavIconKind kind;

  const _NavDestination({required this.label, required this.kind});
}

/// Split floating nav dock:
/// - Left: sleeker `56px` fully rounded frosted-glass pill with 4 fixed icon+label tabs.
/// - Right: slightly larger `64px` primary-filled circular button with white monochrome
///   Excel 2026 logo (opens "Excel through the years").
class _FloatingFrostedNavDock extends StatelessWidget {
  final int selectedIndex;
  final bool isVisible;
  final bool monochrome;
  final GlobalKey excelButtonKey;
  final List<_NavDestination> destinations;
  final ValueChanged<int> onSelected;
  final VoidCallback onExcelTap;

  const _FloatingFrostedNavDock({
    required this.selectedIndex,
    required this.isVisible,
    this.monochrome = false,
    required this.excelButtonKey,
    required this.destinations,
    required this.onSelected,
    required this.onExcelTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = monochrome
        ? Colors.black.withValues(alpha: 0.56)
        : (isDark
              ? const Color(0xFF201F26).withValues(alpha: 0.78)
              : const Color(0xFFDDD4E2).withValues(alpha: 0.72));
    final navBorderColor = monochrome
        ? Colors.white.withValues(alpha: 0.24)
        : (isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.88));
    final activePill = monochrome
        ? Colors.white.withValues(alpha: 0.24)
        : (isDark
              ? scheme.primary.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.92));
    final activeContent = monochrome ? Colors.white : scheme.primary;
    final inactiveContent = monochrome
        ? Colors.white.withValues(alpha: 0.72)
        : (isDark ? scheme.onSurfaceVariant : const Color(0xFF4F3E43));

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 340),
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
        offset: isVisible ? Offset.zero : const Offset(0, 1.6),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          opacity: isVisible ? 1.0 : 0.0,
          child: IgnorePointer(
            ignoring: !isVisible,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                ExcelSpacing.pageMargin,
                0,
                ExcelSpacing.pageMargin,
                bottomPadding + ExcelSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Sleeker liquid-glass 4-tab frosted pill (52px) with crisp rim light
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: ExcelRadius.pill,
                        border: Border.all(
                          color: monochrome
                              ? Colors.white.withValues(alpha: 0.18)
                              : scheme.onSurface.withValues(alpha: 0.06),
                          width: 0.7,
                        ),
                      ),
                      child: FrostedGlassContainer(
                        height: 52,
                        borderRadius: ExcelRadius.pill,
                        blurSigma: 10,
                        color: navBg,
                        borderWidth: 1.0,
                        borderColor: navBorderColor,
                        padding: const EdgeInsets.all(3),
                        boxShadow: DevicePerfService.instance.allowShadows
                            ? [
                                BoxShadow(
                                  color: surfaces.ambientShadow,
                                  blurRadius: 26,
                                  offset: const Offset(0, 10),
                                  spreadRadius: -4,
                                ),
                              ]
                            : null,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final usableWidth = constraints.maxWidth.isFinite
                                ? constraints.maxWidth
                                : 0.0;
                            final slotWidth =
                                usableWidth / destinations.length;
                            void selectByX(double dx) {
                              if (slotWidth <= 0) return;
                              final idx = (dx / slotWidth).floor().clamp(
                                0,
                                destinations.length - 1,
                              );
                              if (idx != selectedIndex) {
                                HapticFeedback.selectionClick();
                                onSelected(idx);
                              }
                            }

                            return GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onHorizontalDragStart: (d) =>
                                  selectByX(d.localPosition.dx),
                              onHorizontalDragUpdate: (d) =>
                                  selectByX(d.localPosition.dx),
                              child: Stack(
                                children: [
                                  // Single sliding highlight pill glides smoothly between tabs
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 260),
                                    curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                                    left: selectedIndex * slotWidth,
                                    top: 0,
                                    bottom: 0,
                                    width: slotWidth,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: activePill,
                                        borderRadius: ExcelRadius.pill,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(
                                      destinations.length,
                                      (index) {
                                        final destination = destinations[index];
                                        final isSelected =
                                            index == selectedIndex;
                                        final showSearchIcon =
                                            index == 1 && isSelected;

                                        return Expanded(
                                          child: _NavIconItem(
                                            destination: showSearchIcon
                                                ? const _NavDestination(
                                                    label: 'Search',
                                                    kind: _NavIconKind.explore,
                                                  )
                                                : destination,
                                            isSelected: isSelected,
                                            useSearchGlyph: showSearchIcon,
                                            activePillColor: activePill,
                                            activeContentColor: activeContent,
                                            inactiveContentColor:
                                                inactiveContent,
                                            onTap: () => onSelected(index),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Slightly larger solid primary circle (76px) with white monochrome Excel logo
                  Container(
                    key: excelButtonKey,
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primary,
                      boxShadow: DevicePerfService.instance.allowShadows
                          ? [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.28),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                                spreadRadius: -2,
                              ),
                            ]
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onExcelTap,
                        customBorder: const CircleBorder(),
                        splashColor: Colors.white.withValues(alpha: 0.20),
                        child: const Center(
                          child: _ExcelMiniMarkWhite(size: 44),
                        ),
                      ),
                    ),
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

class _NavIconItem extends StatelessWidget {
  final _NavDestination destination;
  final bool isSelected;
  final bool useSearchGlyph;
  final Color activePillColor;
  final Color activeContentColor;
  final Color inactiveContentColor;
  final VoidCallback onTap;

  const _NavIconItem({
    required this.destination,
    required this.isSelected,
    this.useSearchGlyph = false,
    required this.activePillColor,
    required this.activeContentColor,
    required this.inactiveContentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = isSelected ? activeContentColor : inactiveContentColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: ExcelRadius.pill,
        splashColor: activePillColor,
        highlightColor: Colors.transparent,
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              useSearchGlyph
                  ? SvgPicture.string(
                      '<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">'
                      '<circle cx="10.5" cy="10.5" r="7.2" fill="#${(iconColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}"/>'
                      '<path d="M16 16L21 21" stroke="#${(iconColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}" stroke-width="3.2" stroke-linecap="round"/>'
                      '<circle cx="10.5" cy="10.5" r="3.2" fill="#FFFFFF" fill-opacity="0.92"/>'
                      '</svg>',
                      width: 20,
                      height: 20,
                    )
                  : _NavDuotoneGlyph(
                      kind: destination.kind,
                      color: iconColor,
                      size: 19,
                      filled: isSelected,
                    ),
              const SizedBox(height: 1.5),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: ExcelTypography.flex(
                  fontSize: 8.5,
                  wght: isSelected ? 650 : 500,
                  wdth: 100,
                  rond: 85,
                  height: 1.0,
                  letterSpacing: 0.1,
                  color: iconColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unclipped white monochrome Excel 2026 emblem extracted from `excel_2026_lockup.png`.
class _ExcelMiniMarkWhite extends StatelessWidget {
  final double size;

  const _ExcelMiniMarkWhite({required this.size});

  @override
  Widget build(BuildContext context) {
    const double sourceWidth = 479;
    const double sourceHeight = 521;
    const double cropTopFraction = 72 / sourceHeight;
    const double cropHeightFraction = (376 - 72) / sourceHeight;

    final double fullImageHeight = size / cropHeightFraction;
    final double fullImageWidth =
        fullImageHeight * (sourceWidth / sourceHeight);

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
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                ExcelAssets.logoLockup,
                fit: BoxFit.contain,
                cacheWidth: 420,
                filterQuality: FilterQuality.low,
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hand-crafted clean duotone/filled SVG icons for all 4 nav destinations
/// (with an Instagram-style compass for Explore!).
class _NavDuotoneGlyph extends StatelessWidget {
  final _NavIconKind kind;
  final Color color;
  final double size;
  final bool filled;

  const _NavDuotoneGlyph({
    required this.kind,
    required this.color,
    required this.size,
    required this.filled,
  });

  String _svg() {
    switch (kind) {
      case _NavIconKind.home:
        if (filled) {
          // 100% solid filled Home icon with crisp negative-space door
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M10.45 3.38C11.35 2.61 12.65 2.61 13.55 3.38L20.55 9.38C21.15 9.89 21.5 10.65 21.5 11.45V18.4C21.5 20.11 20.11 21.5 18.4 21.5H15.2C14.54 21.5 14 20.96 14 20.3V16.2C14 15.09 13.1 14.2 12 14.2C10.9 14.2 10 15.09 10 16.2V20.3C10 20.96 9.46 21.5 8.8 21.5H5.6C3.89 21.5 2.5 20.11 2.5 18.4V11.45C2.5 10.65 2.85 9.89 3.45 9.38L10.45 3.38Z" fill="currentColor"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3.5 10.4L10.8 4.2C11.5 3.6 12.5 3.6 13.2 4.2L20.5 10.4C20.95 10.78 21.2 11.34 21.2 11.92V18.2C21.2 19.75 19.95 21 18.4 21H5.6C4.05 21 2.8 19.75 2.8 18.2V11.92C2.8 11.34 3.05 10.78 3.5 10.4Z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M9.5 17.2H14.5" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
</svg>''';

      case _NavIconKind.explore:
        // Solid filled Instagram-style compass with true transparent diamond cutout (evenodd)
        if (filled) {
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path fill-rule="evenodd" clip-rule="evenodd" d="M12 2.4A9.6 9.6 0 1 0 12 21.6A9.6 9.6 0 1 0 12 2.4ZM16.4 7.6L14.2 14.2L7.6 16.4L9.8 9.8Z" fill="currentColor"/>
  <circle cx="12" cy="12" r="1.35" fill="currentColor"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="1.8"/>
  <path d="M15.8 8.2L13.85 13.85L8.2 15.8L10.15 10.15L15.8 8.2Z" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"/>
</svg>''';

      case _NavIconKind.schedule:
        if (filled) {
          // Solid filled rounded Calendar with true transparent bar & dot cutouts (evenodd)
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path fill-rule="evenodd" clip-rule="evenodd" d="M7 2.8C7.55 2.8 8 3.25 8 3.8V5H16V3.8C16 3.25 16.45 2.8 17 2.8C17.55 2.8 18 3.25 18 3.8V5.1C20.02 5.42 21.5 7.16 21.5 9.25V17.4C21.5 19.66 19.66 21.5 17.4 21.5H6.6C4.34 21.5 2.5 19.66 2.5 17.4V9.25C2.5 7.16 3.98 5.42 6 5.1V3.8C6 3.25 6.45 2.8 7 2.8ZM5.25 9.2H18.75A0.75 0.75 0 0 1 18.75 10.7H5.25A0.75 0.75 0 0 1 5.25 9.2ZM8.5 12.75A1.25 1.25 0 1 0 8.5 15.25A1.25 1.25 0 1 0 8.5 12.75ZM12 12.75A1.25 1.25 0 1 0 12 15.25A1.25 1.25 0 1 0 12 12.75ZM15.5 12.75A1.25 1.25 0 1 0 15.5 15.25A1.25 1.25 0 1 0 15.5 12.75ZM8.5 16.25A1.25 1.25 0 1 0 8.5 18.75A1.25 1.25 0 1 0 8.5 16.25ZM12 16.25A1.25 1.25 0 1 0 12 18.75A1.25 1.25 0 1 0 12 16.25Z" fill="currentColor"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="3.2" y="5.2" width="17.6" height="15.6" rx="3.8" stroke="currentColor" stroke-width="1.8"/>
  <path d="M3.2 9.6H20.8" stroke="currentColor" stroke-width="1.8"/>
  <path d="M8.2 3.3V6.3M15.8 3.3V6.3" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
  <circle cx="8.8" cy="13.8" r="1.1" fill="currentColor"/>
  <circle cx="12" cy="13.8" r="1.1" fill="currentColor"/>
  <circle cx="15.2" cy="13.8" r="1.1" fill="currentColor"/>
</svg>''';

      case _NavIconKind.you:
        if (filled) {
          // 100% solid filled rounded User icon
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="7.8" r="4.3" fill="currentColor"/>
  <path d="M4.2 19.3C4.2 15.85 7.7 13.4 12 13.4C16.3 13.4 19.8 15.85 19.8 19.3C19.8 20.46 18.86 21.4 17.7 21.4H6.3C5.14 21.4 4.2 20.46 4.2 19.3Z" fill="currentColor"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="8.2" r="3.9" stroke="currentColor" stroke-width="1.8"/>
  <path d="M4.8 19.6C4.8 16.4 8 14 12 14C16 14 19.2 16.4 19.2 19.6" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
</svg>''';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: SvgPicture.string(
        _svg(),
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }
}

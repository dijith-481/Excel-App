import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/calendar/view/calendar_screen.dart';
import 'package:excelapp2025/features/discover/view/discover_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/home_content.dart';
import 'package:excelapp2025/features/home/widgets/excel_sheet.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final Set<int> _visitedTabs = {0};

  Widget _buildTab(int index) {
    if (!_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    switch (index) {
      case 0:
        return const HomeContent();
      case 1:
        return const DiscoverScreen();
      case 2:
        return const CalendarScreen();
      case 3:
        return const ProfileScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  static const List<_NavDestination> _destinations = [
    _NavDestination(label: 'Home', kind: _NavIconKind.home),
    _NavDestination(label: 'Explore', kind: _NavIconKind.explore),
    _NavDestination(label: 'Schedule', kind: _NavIconKind.schedule),
    _NavDestination(label: 'You', kind: _NavIconKind.you),
  ];

  void _openAboutExcel() {
    showModalBottomSheet<dynamic>(
      isScrollControlled: true,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(36),
          topRight: Radius.circular(36),
        ),
      ),
      constraints: BoxConstraints(
        minWidth: MediaQuery.of(context).size.width,
      ),
      context: context,
      builder: (context) => Wrap(children: const <Widget>[AboutExcelPopUp()]),
      isDismissible: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IndexCubit, IndexState>(
      builder: (context, state) {
        return Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              IndexedStack(
                index: state.navBarIndex,
                children: List.generate(4, _buildTab),
              ),
              _FloatingFrostedNavDock(
                selectedIndex: state.navBarIndex,
                isVisible: state.isNavBarVisible,
                monochrome: state.navBarIndex == 0 && state.isReelsMode,
                destinations: _destinations,
                onSelected: (index) {
                  setState(() => _visitedTabs.add(index));
                  context.read<IndexCubit>().updateNavIndex(index);
                },
                onExcelTap: _openAboutExcel,
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _NavIconKind { home, explore, schedule, you }

class _NavDestination {
  final String label;
  final _NavIconKind kind;

  const _NavDestination({
    required this.label,
    required this.kind,
  });
}

/// Split floating nav dock:
/// - Left: sleeker `56px` fully rounded frosted-glass pill with 4 fixed icon+label tabs.
/// - Right: slightly larger `64px` primary-filled circular button with white monochrome
///   Excel 2026 logo (opens "Excel through the years").
class _FloatingFrostedNavDock extends StatelessWidget {
  final int selectedIndex;
  final bool isVisible;
  final bool monochrome;
  final List<_NavDestination> destinations;
  final ValueChanged<int> onSelected;
  final VoidCallback onExcelTap;

  const _FloatingFrostedNavDock({
    required this.selectedIndex,
    required this.isVisible,
    this.monochrome = false,
    required this.destinations,
    required this.onSelected,
    required this.onExcelTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    final navBg = monochrome
        ? Colors.black.withValues(alpha: 0.56)
        : surfaces.glassNavBackground;
    final activePill = monochrome
        ? Colors.white.withValues(alpha: 0.18)
        : surfaces.glassNavActivePill;
    final activeContent = monochrome
        ? Colors.white
        : surfaces.glassNavActiveContent;
    final inactiveContent = monochrome
        ? Colors.white.withValues(alpha: 0.68)
        : surfaces.glassNavInactiveContent;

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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Smaller, sleeker fully-rounded 4-tab frosted pill (56px)
                  Expanded(
                    child: FrostedGlassContainer(
                      height: 52,
                      borderRadius: ExcelRadius.pill,
                      blurSigma: ExcelGlass.blurSigma,
                      color: navBg,
                      borderWidth: 0,
                      padding: const EdgeInsets.all(3),
                      boxShadow: [
                        BoxShadow(
                          color: surfaces.ambientShadow,
                          blurRadius: 26,
                          offset: const Offset(0, 10),
                          spreadRadius: -4,
                        ),
                      ],
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final slotWidth = constraints.maxWidth / destinations.length;
                          return Stack(
                            children: [
                              // Single sliding highlight pill glides smoothly between tabs
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 300),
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
                                children: List.generate(destinations.length, (index) {
                                  final destination = destinations[index];
                                  final isSelected = index == selectedIndex;

                                  return Expanded(
                                    child: _NavIconItem(
                                      destination: destination,
                                      isSelected: isSelected,
                                      activePillColor: activePill,
                                      activeContentColor: activeContent,
                                      inactiveContentColor: inactiveContent,
                                      onTap: () => onSelected(index),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Bigger frosted translucent primary circle (68px) with white monochrome Excel logo
                  FrostedGlassContainer(
                    width: 68,
                    height: 68,
                    borderRadius: ExcelRadius.pill,
                    blurSigma: ExcelGlass.blurSigma,
                    color: scheme.primary.withValues(alpha: 0.56),
                    borderWidth: 0,
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.24),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                        spreadRadius: -2,
                      ),
                    ],
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onExcelTap,
                        customBorder: const CircleBorder(),
                        splashColor: Colors.white.withValues(alpha: 0.20),
                        child: const Center(
                          child: _ExcelMiniMarkWhite(size: 40),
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
  final Color activePillColor;
  final Color activeContentColor;
  final Color inactiveContentColor;
  final VoidCallback onTap;

  const _NavIconItem({
    required this.destination,
    required this.isSelected,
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
              _NavDuotoneGlyph(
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
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                ExcelAssets.logoLockup,
                fit: BoxFit.contain,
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

  String _hex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  String _svg() {
    final h = _hex(color);
    switch (kind) {
      case _NavIconKind.home:
        if (filled) {
          // 100% solid filled Home icon with crisp negative-space door
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M10.45 3.38C11.35 2.61 12.65 2.61 13.55 3.38L20.55 9.38C21.15 9.89 21.5 10.65 21.5 11.45V18.4C21.5 20.11 20.11 21.5 18.4 21.5H15.2C14.54 21.5 14 20.96 14 20.3V16.2C14 15.09 13.1 14.2 12 14.2C10.9 14.2 10 15.09 10 16.2V20.3C10 20.96 9.46 21.5 8.8 21.5H5.6C3.89 21.5 2.5 20.11 2.5 18.4V11.45C2.5 10.65 2.85 9.89 3.45 9.38L10.45 3.38Z" fill="$h"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3.5 10.4L10.8 4.2C11.5 3.6 12.5 3.6 13.2 4.2L20.5 10.4C20.95 10.78 21.2 11.34 21.2 11.92V18.2C21.2 19.75 19.95 21 18.4 21H5.6C4.05 21 2.8 19.75 2.8 18.2V11.92C2.8 11.34 3.05 10.78 3.5 10.4Z" stroke="$h" stroke-width="1.8" stroke-linejoin="round"/>
  <path d="M9.5 17.2H14.5" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
</svg>''';

      case _NavIconKind.explore:
        // Solid filled Instagram-style compass with crisp white diamond cutout
        if (filled) {
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="9.6" fill="$h"/>
  <path d="M16.4 7.6L14.2 14.2L7.6 16.4L9.8 9.8L16.4 7.6Z" fill="white"/>
  <circle cx="12" cy="12" r="1.35" fill="$h"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="9" stroke="$h" stroke-width="1.8"/>
  <path d="M15.8 8.2L13.85 13.85L8.2 15.8L10.15 10.15L15.8 8.2Z" stroke="$h" stroke-width="1.7" stroke-linejoin="round"/>
</svg>''';

      case _NavIconKind.schedule:
        if (filled) {
          // Solid filled rounded Calendar with crisp white date dots & top bar
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M7 2.8C7.55 2.8 8 3.25 8 3.8V5H16V3.8C16 3.25 16.45 2.8 17 2.8C17.55 2.8 18 3.25 18 3.8V5.1C20.02 5.42 21.5 7.16 21.5 9.25V17.4C21.5 19.66 19.66 21.5 17.4 21.5H6.6C4.34 21.5 2.5 19.66 2.5 17.4V9.25C2.5 7.16 3.98 5.42 6 5.1V3.8C6 3.25 6.45 2.8 7 2.8Z" fill="$h"/>
  <rect x="4.5" y="9.2" width="15" height="1.5" rx="0.75" fill="white" fill-opacity="0.85"/>
  <circle cx="8.5" cy="14" r="1.25" fill="white"/>
  <circle cx="12" cy="14" r="1.25" fill="white"/>
  <circle cx="15.5" cy="14" r="1.25" fill="white"/>
  <circle cx="8.5" cy="17.5" r="1.25" fill="white"/>
  <circle cx="12" cy="17.5" r="1.25" fill="white"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="3.2" y="5.2" width="17.6" height="15.6" rx="3.8" stroke="$h" stroke-width="1.8"/>
  <path d="M3.2 9.6H20.8" stroke="$h" stroke-width="1.8"/>
  <path d="M8.2 3.3V6.3M15.8 3.3V6.3" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
  <circle cx="8.8" cy="13.8" r="1.1" fill="$h"/>
  <circle cx="12" cy="13.8" r="1.1" fill="$h"/>
  <circle cx="15.2" cy="13.8" r="1.1" fill="$h"/>
</svg>''';

      case _NavIconKind.you:
        if (filled) {
          // 100% solid filled rounded User icon
          return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="7.8" r="4.3" fill="$h"/>
  <path d="M4.2 19.3C4.2 15.85 7.7 13.4 12 13.4C16.3 13.4 19.8 15.85 19.8 19.3C19.8 20.46 18.86 21.4 17.7 21.4H6.3C5.14 21.4 4.2 20.46 4.2 19.3Z" fill="$h"/>
</svg>''';
        }
        return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="8.2" r="3.9" stroke="$h" stroke-width="1.8"/>
  <path d="M4.8 19.6C4.8 16.4 8 14 12 14C16 14 19.2 16.4 19.2 19.6" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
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
      ),
    );
  }
}

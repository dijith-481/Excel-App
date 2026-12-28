import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/calendar/view/calendar_screen.dart';
import 'package:excelapp2025/features/discover/view/discover_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/home_content.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final List<Widget> _screens = const [
    HomeContent(),
    DiscoverScreen(),
    CalendarScreen(),
    ProfileScreen(),
  ];

  static const List<_NavDestination> _destinations = [
    _NavDestination(
      label: 'Home',
      icon: HugeIcons.strokeRoundedHome01,
    ),
    _NavDestination(
      label: 'Explore',
      icon: HugeIcons.strokeRoundedCompass01,
    ),
    _NavDestination(
      label: 'Schedule',
      icon: HugeIcons.strokeRoundedCalendar03,
    ),
    _NavDestination(
      label: 'You',
      icon: HugeIcons.strokeRoundedUser,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IndexCubit, IndexState>(
      builder: (context, state) {
        return Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              IndexedStack(index: state.navBarIndex, children: _screens),
              _FloatingFrostedNavBar(
                selectedIndex: state.navBarIndex,
                destinations: _destinations,
                onSelected: (index) {
                  context.read<IndexCubit>().updateNavIndex(index);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavDestination {
  final String label;
  final List<List<dynamic>> icon;

  const _NavDestination({
    required this.label,
    required this.icon,
  });
}

/// Borderless floating frosted-glass pill navigation dock with 4 items
/// (`Home`, `Explore`, `Schedule`, `You`).
class _FloatingFrostedNavBar extends StatelessWidget {
  final int selectedIndex;
  final List<_NavDestination> destinations;
  final ValueChanged<int> onSelected;

  const _FloatingFrostedNavBar({
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final surfaces = context.excelSurfaces;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          0,
          ExcelSpacing.pageMargin,
          bottomPadding + ExcelSpacing.md,
        ),
        child: FrostedGlassContainer(
          height: 64,
          borderRadius: ExcelRadius.pill,
          blurSigma: ExcelGlass.blurSigma,
          color: surfaces.glassNavBackground,
          borderWidth: 0,
          padding: const EdgeInsets.all(6),
          boxShadow: [
            BoxShadow(
              color: surfaces.ambientShadow,
              blurRadius: 28,
              offset: const Offset(0, 10),
              spreadRadius: -4,
            ),
          ],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(destinations.length, (index) {
              final destination = destinations[index];
              final isSelected = index == selectedIndex;

              return _NavPillItem(
                destination: destination,
                isSelected: isSelected,
                activePillColor: surfaces.glassNavActivePill,
                activeContentColor: surfaces.glassNavActiveContent,
                inactiveContentColor: surfaces.glassNavInactiveContent,
                onTap: () => onSelected(index),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final _NavDestination destination;
  final bool isSelected;
  final Color activePillColor;
  final Color activeContentColor;
  final Color inactiveContentColor;
  final VoidCallback onTap;

  const _NavPillItem({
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
        child: AnimatedContainer(
          duration: ExcelMotion.springMorph,
          curve: ExcelMotion.easeOut,
          height: 52,
          padding: EdgeInsets.symmetric(
            horizontal: isSelected ? 20 : 16,
          ),
          decoration: BoxDecoration(
            color: isSelected ? activePillColor : Colors.transparent,
            borderRadius: ExcelRadius.pill,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              HugeIcon(
                icon: destination.icon,
                color: iconColor,
                size: 22,
                strokeWidth: isSelected ? 2.1 : 1.7,
              ),
              AnimatedSize(
                duration: ExcelMotion.springMorph,
                curve: ExcelMotion.easeOut,
                child: isSelected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: ExcelTypography.labelLg(
                            color: activeContentColor,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

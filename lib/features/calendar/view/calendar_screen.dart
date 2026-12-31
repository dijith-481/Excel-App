import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/services/event_logo_service.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/utils/event_search.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/core/widgets/expressive_swipe_group.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/widgets/pull_to_search_indicator.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_bloc.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_event.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_state.dart';
import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:excelapp2025/features/calendar/data/repository/calendar_repo.dart';
import 'package:excelapp2025/features/calendar/widgets/calendar_card.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/home_content.dart'
    show debugPreviewUpcomingEvents;
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CalendarBloc(calendarRepo: CalendarRepo())
            ..add(LoadCalendarEventsEvent()),
      child: const CalendarScreenView(),
    );
  }
}

class CalendarScreenView extends StatefulWidget {
  const CalendarScreenView({super.key});

  @override
  State<CalendarScreenView> createState() => _CalendarScreenViewState();
}

class _CalendarScreenViewState extends State<CalendarScreenView> {
  static const List<String> _filters = [
    'All',
    'Liked',
    'Registered',
    'Morning',
    'Afternoon',
    'Evening',
  ];

  static final List<DateTime> _excelDays = [
    DateTime(2027, 1, 15), // Day 0
    DateTime(2027, 1, 16), // Day 1
    DateTime(2027, 1, 17), // Day 2
    DateTime(2027, 1, 18), // Day 3
  ];

  int _filterIndex = 0;
  int _selectedDaySlot = 0; // 0 = All, 1 = Day 0 (Jan 15), 2 = Day 1, 3 = Day 2, 4 = Day 3
  bool _didApplyInitialDay = false;
  int _lastFocusTick = 0;

  final ExpressiveSwipeCoordinator _swipeCoordinator =
      ExpressiveSwipeCoordinator();
  final ValueNotifier<double> _pullSearchProgress = ValueNotifier<double>(0.0);
  final ValueNotifier<double> _searchShrinkT = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _hasSearchText = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isRefreshingNotifier = ValueNotifier<bool>(false);

  double _lastScrollOffset = 0.0;
  bool _pullSearchArmed = false;
  bool _pullRefreshArmed = false;
  final PullToSearchGesture _pullGesture = PullToSearchGesture();
  DateTime? _pullSearchFocusedAt;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<CalendarEventModel> _latestFiltered = const [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _swipeCoordinator.dispose();
    _scrollController.dispose();
    _searchShrinkT.dispose();
    _hasSearchText.dispose();
    _isRefreshingNotifier.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchFocusNode.removeListener(_onFocusChanged);
    _searchController.dispose();
    _pullSearchProgress.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final notEmpty = _searchController.text.isNotEmpty;
    if (_hasSearchText.value != notEmpty) {
      _hasSearchText.value = notEmpty;
    }
    setState(() {});
  }

  void _onFocusChanged() {
    if (_searchFocusNode.hasFocus && _searchShrinkT.value != 0.0) {
      _searchShrinkT.value = 0.0;
    }
    setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
  }

  bool _onScheduleScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    final recentlyPullFocused = _pullSearchFocusedAt != null &&
        DateTime.now().difference(_pullSearchFocusedAt!).inMilliseconds < 650;
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        !recentlyPullFocused &&
        _searchFocusNode.hasFocus &&
        (notification.scrollDelta ?? 0) > 2 &&
        notification.metrics.pixels > 0) {
      _searchFocusNode.unfocus();
    }

    if (notification is ScrollEndNotification) {
      _pullSearchProgress.value = 0.0;
      _pullSearchArmed = false;
      _pullRefreshArmed = false;
      _pullGesture.reset();
    }

    if (notification is ScrollUpdateNotification) {
      if (notification.dragDetails != null && !_isRefreshingNotifier.value) {
        final overscroll =
            (-notification.metrics.pixels).clamp(0.0, double.infinity);
        final pull = PullToSearchMetrics.progressForOverscroll(
          notification.metrics.pixels,
        );
        if ((pull - _pullSearchProgress.value).abs() > 0.01) {
          _pullSearchProgress.value = pull;
        }
        final slowPulled = _pullGesture.shouldArmRefresh(overscroll);
        if (pull >= PullToSearchMetrics.refreshArm && slowPulled) {
          if (!_pullRefreshArmed) {
            _pullRefreshArmed = true;
            _pullSearchArmed = false;
            HapticFeedback.mediumImpact();
          }
        } else if (pull < PullToSearchMetrics.refreshDisarm) {
          _pullRefreshArmed = false;
        }
        if (pull >= PullToSearchMetrics.searchArm &&
            pull < PullToSearchMetrics.refreshStageStart) {
          if (!_pullSearchArmed) {
            _pullSearchArmed = true;
            HapticFeedback.selectionClick();
          }
        } else if (pull < PullToSearchMetrics.searchDisarm) {
          _pullSearchArmed = false;
        }
      } else if (_pullSearchProgress.value != 0.0) {
        _pullSearchProgress.value = 0.0;
      }

      final offset = notification.metrics.pixels.clamp(0.0, double.infinity);
      final nextT = _searchFocusNode.hasFocus
          ? 0.0
          : (offset / 96.0).clamp(0.0, 1.0);
      if ((nextT - _searchShrinkT.value).abs() > 0.008) {
        _searchShrinkT.value = nextT;
      }

      final cubit = context.read<IndexCubit>();
      if (offset <= 24) {
        if (!cubit.state.isNavBarVisible) cubit.setNavBarVisible(true);
        _lastScrollOffset = offset;
      } else {
        final delta = offset - _lastScrollOffset;
        if (delta > 84) {
          if (cubit.state.isNavBarVisible) cubit.setNavBarVisible(false);
          _lastScrollOffset = offset;
        } else if (delta < -64) {
          if (!cubit.state.isNavBarVisible) cubit.setNavBarVisible(true);
          _lastScrollOffset = offset;
        }
      }
    }
    return false;
  }

  Future<void> _runPullRefresh() async {
    if (_isRefreshingNotifier.value) return;
    final started = DateTime.now();
    _pullGesture.reset();
    _isRefreshingNotifier.value = true;
    HapticFeedback.mediumImpact();
    try {
      final bloc = context.read<CalendarBloc>();
      final done = bloc.stream
          .firstWhere((s) => s is CalendarLoaded || s is CalendarError)
          .timeout(const Duration(seconds: 12));
      bloc.add(RefreshCalendarEventsEvent());
      await done;
    } catch (_) {
      // Keep cached schedule if refresh fails
    } finally {
      final remaining =
          const Duration(milliseconds: 750) - DateTime.now().difference(started);
      if (remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }
      if (mounted) {
        _isRefreshingNotifier.value = false;
        _pullSearchProgress.value = 0.0;
      }
    }
  }

  List<DateTime> _resolveDays(CalendarState state) {
    final days = <DateTime>[..._excelDays];
    if (state is CalendarLoaded && state.availableDates.isNotEmpty) {
      for (final d in state.availableDates) {
        if (!days.any((existing) => existing.isSameDay(d))) {
          days.add(DateTime(d.year, d.month, d.day));
        }
      }
      days.sort();
    }
    return days;
  }

  void _applyInitialDayAndScroll(
    List<DateTime> days,
    CalendarState state,
  ) {
    if (_didApplyInitialDay) return;
    _didApplyInitialDay = true;
    final now = DateTime.now();
    final todayIdx = days.indexWhere((d) => d.isSameDay(now));
    if (todayIdx < 0) return;

    final dayKey = days[todayIdx];
    final dayEvents = state is CalendarLoaded
        ? (state.eventsByDate[dayKey] ?? const <CalendarEventModel>[])
        : const <CalendarEventModel>[];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _selectedDaySlot = todayIdx + 1);
      if (dayEvents.isNotEmpty && _scrollController.hasClients) {
        final targetIdx = dayEvents.indexWhere(
          (e) => !e.datetime.toLocal().isBefore(now),
        );
        if (targetIdx > 0) {
          final offset = (targetIdx * CalendarCard.itemExtent).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.animateTo(
            offset,
            duration: const Duration(milliseconds: 420),
            curve: ExcelMotion.easeOut,
          );
        }
      }
    });
  }

  List<CalendarEventModel> _filterEvents(
    List<CalendarEventModel> source,
    Set<int> favIds,
    Set<int> registeredIds,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final filter = _filters[_filterIndex];

    final preFiltered = <CalendarEventModel>[];
    for (final e in source) {
      if (filter == 'Liked' && !favIds.contains(e.id)) continue;
      if (filter == 'Registered' && !registeredIds.contains(e.id)) continue;
      final hour = e.datetime.toLocal().hour;
      if (filter == 'Morning' && hour >= 12) continue;
      if (filter == 'Afternoon' && (hour < 12 || hour >= 17)) continue;
      if (filter == 'Evening' && hour < 17) continue;
      preFiltered.add(e);
    }

    if (query.isEmpty) return preFiltered;

    final scored = <(CalendarEventModel, int)>[];
    for (final e in preFiltered) {
      final score = EventSearch.scoreCalendarEvent(e, query);
      if (score > 0) scored.add((e, score));
    }

    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      if (cmp != 0) return cmp;
      return a.$1.name.length.compareTo(b.$1.name.length);
    });
    return scored.map((p) => p.$1).toList(growable: false);
  }

  void _openFirstMatchedSchedule() {
    _searchFocusNode.unfocus();
    if (_latestFiltered.isEmpty) return;
    final first = _latestFiltered.first;
    final preview = EventModel(
      id: first.id,
      name: first.name,
      icon: first.icon,
      eventType: 'Event',
      category: '',
      about: '',
      datetime: first.datetime,
      venue: first.venue,
      day: 1,
      prizeMoney: null,
      needRegistration: false,
      isTeam: false,
      eventHead1: null,
      eventHead1Id: null,
      eventHead2: null,
      eventHead2Id: null,
    );
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: first.id,
          previewEvent: preview,
          routeAnimation: animation,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  void _onSelectDaySlot(int slot, List<DateTime> days, CalendarState state) {
    if (slot == _selectedDaySlot) return;
    setState(() => _selectedDaySlot = slot);
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
    if (slot > 0 && state is CalendarLoaded) {
      context.read<CalendarBloc>().add(SelectDateEvent(date: days[slot - 1]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final searchActive =
        _searchFocusNode.hasFocus || _searchController.text.isNotEmpty;

    return BlocSelector<IndexCubit, IndexState, int>(
      selector: (s) => s.navBarIndex,
      builder: (context, navBarIndex) => PredictiveBackGestureListener(
        enabled: navBarIndex == 2 && searchActive,
        onProgress: (p) => _searchShrinkT.value = p.clamp(0.0, 1.0),
        onCommit: () {
          context.read<IndexCubit>().markBackHandledByChild();
          _clearSearch();
        },
        child: PopScope(
          canPop: !(navBarIndex == 2 && searchActive),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && navBarIndex == 2 && searchActive) {
              context.read<IndexCubit>().markBackHandledByChild();
              _clearSearch();
            }
          },
          child: BlocListener<IndexCubit, IndexState>(
            listenWhen: (prev, curr) =>
                curr.exploreSearchFocusTick != prev.exploreSearchFocusTick,
            listener: (context, state) {
              if (state.navBarIndex == 2 &&
                  state.exploreSearchFocusTick != _lastFocusTick) {
                _lastFocusTick = state.exploreSearchFocusTick;
                if (_searchFocusNode.hasFocus) {
                  _searchFocusNode.unfocus();
                } else {
                  _searchFocusNode.requestFocus();
                }
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (_searchFocusNode.hasFocus) _searchFocusNode.unfocus();
              },
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                backgroundColor: Colors.transparent,
                body: BlocBuilder<CalendarBloc, CalendarState>(
                  builder: (context, state) {
                    final days = _resolveDays(state);
                    _applyInitialDayAndScroll(days, state);

                    final activeSlot = _selectedDaySlot.clamp(0, days.length);
                    final List<CalendarEventModel> rawDayEvents;
                    if (state is CalendarLoaded && state.allEvents.isNotEmpty) {
                      rawDayEvents = activeSlot == 0
                          ? state.allEvents
                          : (state.eventsByDate[days[activeSlot - 1]] ??
                              const []);
                    } else if (kDebugMode) {
                      rawDayEvents = activeSlot == 0
                          ? _debugScheduleAllDays()
                          : _debugScheduleForDay(activeSlot - 1);
                    } else {
                      rawDayEvents = const [];
                    }

                    final activeFilter = _filters[_filterIndex];
                    final isLikedFilter = activeFilter == 'Liked';
                    final isRegFilter = activeFilter == 'Registered';

                    Widget buildListLayer(Set<int> favIds, Set<int> regIds) {
                      final filtered =
                          _filterEvents(rawDayEvents, favIds, regIds);
                      _latestFiltered = filtered;
                      return _buildScheduleBody(
                        state,
                        filtered,
                        topPad + 120,
                        bottomPad + 148,
                      );
                    }

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: isLikedFilter
                              ? BlocSelector<FavoritesBloc, FavoritesState,
                                  Set<int>>(
                                  selector: (s) => s.favoriteIds,
                                  builder: (_, favs) =>
                                      buildListLayer(favs, const {}),
                                )
                              : (isRegFilter
                                  ? BlocSelector<ProfileBloc, ProfileState,
                                      Set<int>>(
                                      selector: (s) => s is ProfileLoaded
                                          ? s.profileModel.registeredEvents
                                              .map((e) => e.id)
                                              .toSet()
                                          : const {},
                                      builder: (_, regs) =>
                                          buildListLayer(const {}, regs),
                                    )
                                  : buildListLayer(const {}, const {})),
                        ),

                        // Floating top search header (isolates its own viewInsetsOf!)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: _CalendarTopHeader(
                            scheme: scheme,
                            isDark: isDark,
                            topPad: topPad,
                            searchShrinkT: _searchShrinkT,
                            hasSearchText: _hasSearchText,
                            searchController: _searchController,
                            searchFocusNode: _searchFocusNode,
                            onSubmitted: _openFirstMatchedSchedule,
                            filters: _filters,
                            selectedFilterIndex: _filterIndex,
                            onFilterSelected: (i) {
                              if (i != _filterIndex) {
                                setState(() => _filterIndex = i);
                              }
                            },
                          ),
                        ),

                        ValueListenableBuilder<bool>(
                          valueListenable: _isRefreshingNotifier,
                          builder: (_, isRefreshing, __) =>
                              PullToSearchIndicator(
                            progress: _pullSearchProgress,
                            topOffset: topPad + 118,
                            isSearchActive: searchActive,
                            isRefreshing: isRefreshing,
                          ),
                        ),

                        // Bottom Day Switcher (isolates its own viewInsetsOf!)
                        _CalendarBottomControls(
                          scheme: scheme,
                          isDark: isDark,
                          bottomPad: bottomPad,
                          days: days,
                          activeSlot: activeSlot,
                          filters: _filters,
                          selectedFilterIndex: _filterIndex,
                          onSelectDaySlot: (slot) =>
                              _onSelectDaySlot(slot, days, state),
                          onFilterSelected: (i) {
                            if (i != _filterIndex) {
                              setState(() => _filterIndex = i);
                            }
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleBody(
    CalendarState state,
    List<CalendarEventModel> events,
    double topPad,
    double bottomPad,
  ) {
    final scheme = context.excelColors;

    if (state is CalendarLoading && events.isEmpty) {
      return Center(
        child: ExcelMonochromeLoader(size: 68, color: scheme.primary),
      );
    }

    if (events.isEmpty) {
      return _CalendarEmptyState(
        topPad: topPad,
        bottomPad: bottomPad,
        isLikedOnly: _filters[_filterIndex] == 'Liked',
        isError: state is CalendarError,
      );
    }

    return Listener(
      onPointerUp: (_) {
        if (_pullRefreshArmed) {
          _pullRefreshArmed = false;
          _pullSearchArmed = false;
          _pullSearchProgress.value = 0.0;
          _runPullRefresh();
        } else if (_pullSearchArmed) {
          _pullSearchArmed = false;
          _pullSearchProgress.value = 0.0;
          final active =
              _searchFocusNode.hasFocus || _searchController.text.isNotEmpty;
          if (active) {
            _clearSearch();
          } else {
            _pullSearchFocusedAt = DateTime.now();
            _searchFocusNode.requestFocus();
          }
        } else if (_pullSearchProgress.value != 0.0) {
          _pullSearchProgress.value = 0.0;
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScheduleScroll,
        child: ListView.builder(
          // Stable key: reuses mounted CalendarCards instead of tearing down
          // the entire list on every day switch!
          key: const PageStorageKey<String>('schedule_list_main'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemExtent: CalendarCard.itemExtent,
          cacheExtent: 600,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          padding: EdgeInsets.fromLTRB(
            ExcelSpacing.pageMargin - 4,
            topPad,
            ExcelSpacing.pageMargin,
            bottomPad,
          ),
          itemCount: events.length,
          itemBuilder: (context, index) => CalendarCard(
            key: ValueKey<String>(
              '${events[index].id}-${events[index].roundId}-${events[index].datetime.millisecondsSinceEpoch}',
            ),
            event: events[index],
            accent: EventLogoService.accentColor(
              eventId: events[index].id,
              eventName: events[index].name,
            ),
            showLineBelow: index < events.length - 1,
            index: index,
            totalCount: events.length,
            swipeCoordinator: _swipeCoordinator,
          ),
        ),
      ),
    );
  }
}

class _CalendarTopHeader extends StatelessWidget {
  final ColorScheme scheme;
  final bool isDark;
  final double topPad;
  final ValueNotifier<double> searchShrinkT;
  final ValueNotifier<bool> hasSearchText;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onSubmitted;
  final List<String> filters;
  final int selectedFilterIndex;
  final ValueChanged<int> onFilterSelected;

  const _CalendarTopHeader({
    required this.scheme,
    required this.isDark,
    required this.topPad,
    required this.searchShrinkT,
    required this.hasSearchText,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSubmitted,
    required this.filters,
    required this.selectedFilterIndex,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 80;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.surface.withValues(alpha: 0.86),
              scheme.surface.withValues(alpha: 0.54),
              scheme.surface.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.72, 1.0],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<double>(
              valueListenable: searchShrinkT,
              builder: (context, rawT, _) {
                final t = (isKeyboardOpen && rawT < 0.01) ? 0.0 : rawT;
                final topGap = topPad + lerpDouble(12.0, 6.0, t)!;
                final barHeight = lerpDouble(58.0, 44.0, t)!;
                final hPad = lerpDouble(18.0, 14.0, t)!;
                final iconSize = lerpDouble(24.0, 19.0, t)!;
                final gap = lerpDouble(12.0, 9.0, t)!;
                final fontSize = lerpDouble(17.0, 15.0, t)!;
                final closeSize = lerpDouble(22.0, 18.0, t)!;
                final hMargin =
                    ExcelSpacing.pageMargin + lerpDouble(0.0, 16.0, t)!;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: topGap),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: hMargin),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: barHeight,
                              padding: EdgeInsets.symmetric(horizontal: hPad),
                              decoration: BoxDecoration(
                                borderRadius: ExcelRadius.pill,
                                color: (isDark
                                        ? const Color(0xFF26242E)
                                        : const Color(0xFFEBE4EE))
                                    .withValues(alpha: lerpDouble(0.90, 0.94, t)!),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: isDark ? 0.14 : 0.92,
                                  ),
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Transform.rotate(
                                    angle: -0.08,
                                    child: HugeIcon(
                                      icon: HugeIcons.strokeRoundedSearch01,
                                      color: scheme.primary,
                                      size: iconSize,
                                      strokeWidth: 2.8,
                                    ),
                                  ),
                                  SizedBox(width: gap),
                                  Expanded(
                                    child: TextField(
                                      controller: searchController,
                                      focusNode: searchFocusNode,
                                      textInputAction: TextInputAction.search,
                                      onSubmitted: (_) => onSubmitted(),
                                      style: ExcelTypography.flex(
                                        fontSize: fontSize,
                                        opsz: 16,
                                        wght: 620,
                                        wdth: 104,
                                        rond: 80,
                                        color: scheme.onSurface,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Search schedule…',
                                        hintStyle: ExcelTypography.flex(
                                          fontSize: fontSize,
                                          opsz: 16,
                                          wght: 540,
                                          wdth: 102,
                                          rond: 80,
                                          color: scheme.onSurfaceVariant
                                              .withValues(alpha: 0.72),
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                  ValueListenableBuilder<bool>(
                                    valueListenable: hasSearchText,
                                    builder: (_, hasText, __) {
                                      if (!hasText) {
                                        return const SizedBox.shrink();
                                      }
                                      return GestureDetector(
                                        onTap: searchController.clear,
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: closeSize,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              showModalBottomSheet<dynamic>(
                                isScrollControlled: true,
                                useRootNavigator: true,
                                backgroundColor: Colors.transparent,
                                barrierColor:
                                    Colors.black.withValues(alpha: 0.16),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(32),
                                    topRight: Radius.circular(32),
                                  ),
                                ),
                                context: context,
                                builder: (sheetCtx) => PredictiveBackWrapper(
                                  style: PredictiveBackStyle.sheet,
                                  onBack: () => Navigator.of(sheetCtx).pop(),
                                  child: notificationsModal(sheetCtx),
                                ),
                                isDismissible: true,
                              );
                            },
                            child: Container(
                              width: barHeight,
                              height: barHeight,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (isDark
                                        ? const Color(0xFF26242E)
                                        : const Color(0xFFEBE4EE))
                                    .withValues(alpha: lerpDouble(0.90, 0.94, t)!),
                                border: Border.all(
                                  color: (isDark ? Colors.white : Colors.black)
                                      .withValues(
                                    alpha: lerpDouble(0.08, 0.12, t)!,
                                  ),
                                  width: 0.8,
                                ),
                              ),
                              child: Center(
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedNotification02,
                                  color: scheme.onSurface,
                                  size: iconSize - 2,
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: ExcelMotion.easeOut,
              child: isKeyboardOpen
                  ? const SizedBox(width: double.infinity, height: 0)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ExcelSpacing.pageMargin,
                          ),
                          child: ClipRRect(
                            borderRadius: ExcelRadius.pill,
                            child: _CalendarFilterChips(
                              filters: filters,
                              selectedIndex: selectedFilterIndex,
                              onSelected: onFilterSelected,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarBottomControls extends StatefulWidget {
  final ColorScheme scheme;
  final bool isDark;
  final double bottomPad;
  final List<DateTime> days;
  final int activeSlot;
  final List<String> filters;
  final int selectedFilterIndex;
  final ValueChanged<int> onSelectDaySlot;
  final ValueChanged<int> onFilterSelected;

  const _CalendarBottomControls({
    required this.scheme,
    required this.isDark,
    required this.bottomPad,
    required this.days,
    required this.activeSlot,
    required this.filters,
    required this.selectedFilterIndex,
    required this.onSelectDaySlot,
    required this.onFilterSelected,
  });

  @override
  State<_CalendarBottomControls> createState() =>
      _CalendarBottomControlsState();
}

class _CalendarBottomControlsState extends State<_CalendarBottomControls> {
  bool _lastKeyboardOpen = false;

  @override
  Widget build(BuildContext context) {
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = keyboardBottom > 80;

    if (isKeyboardOpen != _lastKeyboardOpen) {
      _lastKeyboardOpen = isKeyboardOpen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final cubit = context.read<IndexCubit>();
        if (cubit.state.navBarIndex == 2 &&
            cubit.state.isNavBarVisible == isKeyboardOpen) {
          cubit.setNavBarVisible(!isKeyboardOpen);
        }
      });
    }

    return BlocSelector<IndexCubit, IndexState, bool>(
      selector: (s) => s.isNavBarVisible,
      builder: (context, isNavBarVisible) {
        return AnimatedPositioned(
          duration: Duration(milliseconds: isKeyboardOpen ? 0 : 260),
          curve: ExcelMotion.easeOut,
          left: 0,
          right: 0,
          bottom: isKeyboardOpen
              ? keyboardBottom + 8
              : (isNavBarVisible
                  ? widget.bottomPad + ExcelSpacing.md + 58
                  : widget.bottomPad + ExcelSpacing.md),
          child: RepaintBoundary(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: ExcelMotion.easeOut,
                  margin: EdgeInsets.only(
                    left: ExcelSpacing.pageMargin,
                    right: (isKeyboardOpen || !isNavBarVisible)
                        ? ExcelSpacing.pageMargin
                        : ExcelSpacing.pageMargin + 88.0,
                  ),
                  height: 40,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: ExcelRadius.pill,
                    color: (widget.isDark
                            ? const Color(0xFF2A2931)
                            : const Color(0xFFDDD4E2))
                        .withValues(alpha: 0.92),
                    border: Border.all(
                      color: Colors.white
                          .withValues(alpha: widget.isDark ? 0.14 : 0.90),
                      width: 1.0,
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final totalTabs = widget.days.length + 1;
                      final segW = constraints.maxWidth / totalTabs;

                      void selectSlotByX(double dx) {
                        final slot =
                            (dx / segW).floor().clamp(0, totalTabs - 1);
                        if (slot != widget.activeSlot) {
                          HapticFeedback.selectionClick();
                          widget.onSelectDaySlot(slot);
                        }
                      }

                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: (d) =>
                            selectSlotByX(d.localPosition.dx),
                        onHorizontalDragUpdate: (d) =>
                            selectSlotByX(d.localPosition.dx),
                        child: Stack(
                          children: [
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 240),
                              curve: ExcelMotion.easeOut,
                              left: widget.activeSlot * segW,
                              top: 0,
                              bottom: 0,
                              width: segW,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: widget.scheme.primary,
                                  borderRadius: ExcelRadius.pill,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Row(
                                children: List.generate(totalTabs, (slot) {
                                  final active = slot == widget.activeSlot;
                                  String label;
                                  if (slot == 0) {
                                    label = 'All';
                                  } else {
                                    final d = widget.days[slot - 1];
                                    if (d.isSameDay(DateTime.now())) {
                                      label = 'Today';
                                    } else if (d.year == 2027 &&
                                        d.month == 1 &&
                                        d.day >= 15 &&
                                        d.day <= 18) {
                                      label = 'Day ${d.day - 15}';
                                    } else {
                                      label = 'Day ${slot - 1}';
                                    }
                                  }
                                  return Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => widget.onSelectDaySlot(slot),
                                      child: Center(
                                        child: Text(
                                          label,
                                          maxLines: 1,
                                          softWrap: false,
                                          overflow: TextOverflow.ellipsis,
                                          style: ExcelTypography.labelSm(
                                            color: active
                                                ? Colors.white
                                                : widget.scheme.onSurface,
                                          ).copyWith(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: ExcelMotion.easeOut,
                  child: isKeyboardOpen
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(
                            ExcelSpacing.pageMargin,
                            8,
                            ExcelSpacing.pageMargin,
                            0,
                          ),
                          child: _CalendarFilterChips(
                            filters: widget.filters,
                            selectedIndex: widget.selectedFilterIndex,
                            onSelected: widget.onFilterSelected,
                          ),
                        )
                      : const SizedBox(width: double.infinity, height: 0),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CalendarFilterChips extends StatelessWidget {
  final List<String> filters;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CalendarFilterChips({
    required this.filters,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final label = filters[index];
          final isSelected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onSelected(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: ExcelMotion.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: isSelected
                    ? scheme.primary
                    : (isDark
                            ? const Color(0xFF2A2931)
                            : const Color(0xFFE7DFEC))
                        .withValues(alpha: 0.90),
                borderRadius: ExcelRadius.pill,
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.24)
                      : Colors.black.withValues(alpha: 0.09),
                  width: 0.8,
                ),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (label == 'Liked') ...[
                      Icon(
                        isSelected
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 12,
                        color: isSelected ? Colors.white : scheme.onSurface,
                      ),
                      const SizedBox(width: 4),
                    ],
                    if (label == 'Registered') ...[
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 12,
                        color: isSelected ? Colors.white : scheme.onSurface,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: ExcelTypography.labelSm(
                        color: isSelected ? Colors.white : scheme.onSurface,
                      ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CalendarEmptyState extends StatelessWidget {
  final double topPad;
  final double bottomPad;
  final bool isLikedOnly;
  final bool isError;

  const _CalendarEmptyState({
    required this.topPad,
    required this.bottomPad,
    required this.isLikedOnly,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final emptyBottom = kb > 80 ? kb + 96 : bottomPad;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        ExcelSpacing.pageMargin,
        topPad,
        ExcelSpacing.pageMargin,
        emptyBottom,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isLikedOnly
                  ? Icons.favorite_border_rounded
                  : (isError
                      ? Icons.cloud_off_rounded
                      : Icons.event_busy_rounded),
              size: 54,
              color: isLikedOnly ? const Color(0xFFE11D48) : scheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isLikedOnly
                  ? 'NO LIKED EVENTS'
                  : (isError ? 'OFFLINE RIGHT NOW' : 'QUIET DAY'),
              textAlign: TextAlign.center,
              style: ExcelTypography.flex(
                fontSize: 26,
                wght: 920,
                wdth: 118,
                rond: 100,
                slnt: -6,
                letterSpacing: -0.9,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isLikedOnly
                  ? 'Swipe left on any event in Explore to save it.'
                  : 'No sessions match this filter.',
              textAlign: TextAlign.center,
              style: ExcelTypography.bodyMd(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

List<CalendarEventModel> _debugScheduleAllDays() {
  return debugPreviewUpcomingEvents()
      .map(
        (e) => CalendarEventModel(
          id: e.id,
          name: e.name,
          icon: e.icon,
          datetime: e.datetime,
          venue: e.venue,
        ),
      )
      .toList();
}

List<CalendarEventModel> _debugScheduleForDay(int dayIndex) {
  final targetDay = dayIndex + 1;
  return debugPreviewUpcomingEvents()
      .where((e) => e.day == targetDay)
      .map(
        (e) => CalendarEventModel(
          id: e.id,
          name: e.name,
          icon: e.icon,
          datetime: e.datetime,
          venue: e.venue,
        ),
      )
      .toList();
}

extension DateComparison on DateTime {
  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}

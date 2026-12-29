import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/pull_to_search_indicator.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_bloc.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_event.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_state.dart';
import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:excelapp2025/features/calendar/data/repository/calendar_repo.dart';
import 'package:excelapp2025/features/calendar/widgets/calendar_card.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/home/view/home_content.dart'
    show debugPreviewUpcomingEvents;
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fuzzywuzzy/fuzzywuzzy.dart';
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
  static const List<Color> _accentCycle = [
    Color(0xFFB50B56), // Magenta
    Color(0xFF006978), // Teal
    Color(0xFFC8430E), // Coral
    Color(0xFF5B35B5), // Violet
  ];

  static const List<String> _filters = [
    'All',
    'Liked',
    'Registered',
    'Morning',
    'Afternoon',
    'Evening',
  ];

  int _filterIndex = 0;
  int _selectedDaySlot = 0; // 0 = All, 1 = Day 1, 2 = Day 2, 3 = Day 3
  bool _didApplyInitialDay = false;
  int _lastFocusTick = 0;
  final ValueNotifier<double> _pullSearchProgress = ValueNotifier<double>(0.0);
  double _lastScrollOffset = 0.0;
  bool _pullSearchArmed = false;
  bool _pullRefreshArmed = false;
  bool _isPullRefreshing = false;
  final PullToSearchGesture _pullGesture = PullToSearchGesture();
  DateTime? _pullSearchFocusedAt;
  bool _lastKeyboardOpen = false;
  final ValueNotifier<double> _searchShrinkT = ValueNotifier<double>(0.0);
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchShrinkT.dispose();
    _searchController.dispose();
    _pullSearchProgress.dispose();
    _searchFocusNode.dispose();
    super.dispose();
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
      if (notification.dragDetails != null && !_isPullRefreshing) {
        final overscroll = (-notification.metrics.pixels).clamp(
          0.0,
          double.infinity,
        );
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
    if (_isPullRefreshing) return;
    final started = DateTime.now();
    _pullGesture.reset();
    setState(() => _isPullRefreshing = true);
    HapticFeedback.mediumImpact();
    try {
      final bloc = context.read<CalendarBloc>();
      final done = bloc.stream
          .firstWhere((s) => s is CalendarLoaded || s is CalendarError)
          .timeout(const Duration(seconds: 12));
      bloc.add(RefreshCalendarEventsEvent());
      await done;
    } catch (_) {
      // Keep cached schedule if the refresh fails; loader still dismisses cleanly.
    } finally {
      final remaining =
          const Duration(milliseconds: 750) - DateTime.now().difference(started);
      if (remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }
      if (mounted) {
        setState(() => _isPullRefreshing = false);
        _pullSearchProgress.value = 0.0;
      }
    }
  }

  List<DateTime> _resolveDays(CalendarState state) {
    if (state is CalendarLoaded && state.availableDates.isNotEmpty) {
      return state.availableDates.take(3).toList();
    }
    return [
      DateTime(2027, 1, 15),
      DateTime(2027, 1, 16),
      DateTime(2027, 1, 17),
    ];
  }

  void _applyInitialDayAndScroll(
    List<DateTime> days,
    List<CalendarEventModel> allEvents,
  ) {
    if (_didApplyInitialDay) return;
    _didApplyInitialDay = true;
    final now = DateTime.now();
    final todayIdx = days.indexWhere((d) => d.isSameDay(now));
    if (todayIdx < 0) return; // Not a fest day -> stay on "All" (slot 0)

    final dayEvents = allEvents
        .where((e) => e.datetime.toLocal().isSameDay(days[todayIdx]))
        .toList()
      ..sort((a, b) => a.datetime.compareTo(b.datetime));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _selectedDaySlot = todayIdx + 1);
      if (dayEvents.isNotEmpty && _scrollController.hasClients) {
        final targetIdx = dayEvents.indexWhere(
          (e) => !e.datetime.toLocal().isBefore(now),
        );
        if (targetIdx > 0) {
          final offset = (targetIdx * 82.0).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.animateTo(
            offset,
            duration: const Duration(milliseconds: 420),
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          );
        }
      }
    });
  }

  List<CalendarEventModel> _filterEvents(
    List<CalendarEventModel> source,
    BuildContext context,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final filter = _filters[_filterIndex];
    final favState =
        filter == 'Liked' ? context.watch<FavoritesBloc>().state : null;
    final profileState =
        filter == 'Registered' ? context.watch<ProfileBloc>().state : null;
    final registeredIds = profileState is ProfileLoaded
        ? profileState.profileModel.registeredEvents.map((e) => e.id).toSet()
        : const <int>{};

    final preFiltered = source.where((e) {
      if (filter == 'Liked' && !(favState?.isFavorite(e.id) ?? false)) {
        return false;
      }
      if (filter == 'Registered' && !registeredIds.contains(e.id)) return false;
      final hour = e.datetime.toLocal().hour;
      if (filter == 'Morning' && hour >= 12) return false;
      if (filter == 'Afternoon' && (hour < 12 || hour >= 17)) return false;
      if (filter == 'Evening' && hour < 17) return false;
      return true;
    }).toList();

    if (query.isEmpty) {
      preFiltered.sort((a, b) => a.datetime.compareTo(b.datetime));
      return preFiltered;
    }

    final tokenSplitter = RegExp(r'[\s_\-]+');
    final scored = <(CalendarEventModel, int)>[];
    for (final e in preFiltered) {
      final name = e.name.toLowerCase().trim();
      final nameTokens = name.split(tokenSplitter);
      final venue = e.venue.toLowerCase();

      int score = 0;
      if (name == query) {
        score = 1000;
      } else if (name.startsWith(query)) {
        score = 900;
      } else if (nameTokens.any((t) => t.startsWith(query))) {
        score = 820;
      } else if (name.contains(query)) {
        score = 740;
      } else if (venue.contains(query)) {
        score = 550;
      } else {
        final nameFuzzy = partialRatio(query, name);
        final tokenFuzzy = tokenSetRatio(query, name);
        final best = nameFuzzy > tokenFuzzy ? nameFuzzy : tokenFuzzy;
        if (best >= 74) score = 100 + best;
      }

      if (score > 0) scored.add((e, score));
    }
    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      if (cmp != 0) return cmp;
      return a.$1.name.length.compareTo(b.$1.name.length);
    });
    return scored.map((p) => p.$1).toList();
  }

  void _openFirstMatchedSchedule(List<CalendarEventModel> events) {
    // Production UX: close keyboard while keeping the search text intact!
    _searchFocusNode.unfocus();
    if (events.isEmpty) return;
    final first = events.first;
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
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: first.id,
          previewEvent: preview,
          routeAnimation: animation,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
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

    final searchActive =
        _searchFocusNode.hasFocus || _searchController.text.isNotEmpty;

    return BlocSelector<IndexCubit, IndexState, int>(
      selector: (s) => s.navBarIndex,
      builder: (context, navBarIndex) => PredictiveBackGestureListener(
        enabled: navBarIndex == 2 && searchActive,
        onProgress: (p) {
          _searchShrinkT.value = p.clamp(0.0, 1.0);
        },
        onCommit: () {
          _searchController.clear();
          _searchFocusNode.unfocus();
          setState(() {});
        },
        child: PopScope(
        canPop: !(navBarIndex == 2 && searchActive),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && navBarIndex == 2 && searchActive) {
            _searchController.clear();
            _searchFocusNode.unfocus();
            setState(() {});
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
            final allSource = (state is CalendarLoaded && state.events.isNotEmpty)
                ? state.events
                : (kDebugMode ? _debugScheduleAllDays() : const <CalendarEventModel>[]);
            _applyInitialDayAndScroll(days, allSource);

            final maxSlot = days.length; // 0 = All, 1..days.length = specific day
            final activeSlot = _selectedDaySlot.clamp(0, maxSlot);

            final List<CalendarEventModel> rawDayEvents;
            if (state is CalendarLoaded && state.events.isNotEmpty) {
              rawDayEvents = activeSlot == 0
                  ? List<CalendarEventModel>.from(state.events)
                  : state.events
                      .where((e) => e.datetime
                          .toLocal()
                          .isSameDay(days[activeSlot - 1]))
                      .toList();
            } else if (kDebugMode) {
              rawDayEvents = activeSlot == 0
                  ? _debugScheduleAllDays()
                  : _debugScheduleForDay(activeSlot - 1);
            } else {
              rawDayEvents = const [];
            }

            final filtered = _filterEvents(rawDayEvents, context);

            return Stack(
              fit: StackFit.expand,
              children: [
                // Full-height timeline list (constant height -> zero scroll feedback loop!)
                Positioned.fill(
                  child: _buildScheduleBody(
                    state,
                    filtered,
                    topPad + 120,
                    bottomPad + 148,
                    emptyBottomPad:
                        bottomPad + (isKeyboardOpen ? keyboardBottom + 96 : 0),
                  ),
                ),

                // Floating top search bar + filter chips (exact Explore feel!)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: RepaintBoundary(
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
                          valueListenable: _searchShrinkT,
                          builder: (context, rawT, _) {
                            final t =
                                (isKeyboardOpen && rawT < 0.01) ? 0.0 : rawT;
                            final topGap = topPad + lerpDouble(12.0, 6.0, t)!;
                            final barHeight = lerpDouble(58.0, 44.0, t)!;
                            final hPad = lerpDouble(18.0, 14.0, t)!;
                            final iconSize = lerpDouble(24.0, 19.0, t)!;
                            final gap = lerpDouble(12.0, 9.0, t)!;
                            final fontSize = lerpDouble(17.0, 15.0, t)!;
                            final closeSize = lerpDouble(22.0, 18.0, t)!;
                            final hMargin = ExcelSpacing.pageMargin +
                                lerpDouble(0.0, 16.0, t)!;

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: topGap),
                                Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: hMargin),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: ExcelRadius.pill,
                                            border: Border.all(
                                              color: Colors.black.withValues(
                                                alpha:
                                                    lerpDouble(0.08, 0.12, t)!,
                                              ),
                                              width: 0.8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: lerpDouble(
                                                      0.04, 0.10, t)!,
                                                ),
                                                blurRadius:
                                                    lerpDouble(10.0, 18.0, t)!,
                                                offset: Offset(
                                                  0,
                                                  lerpDouble(3.0, 6.0, t)!,
                                                ),
                                                spreadRadius: -4,
                                              ),
                                            ],
                                          ),
                                          child: Container(
                                            height: barHeight,
                                            padding: EdgeInsets.symmetric(
                                              horizontal: hPad,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius: ExcelRadius.pill,
                                              color: (isDark
                                                      ? const Color(0xFF26242E)
                                                      : const Color(0xFFEBE4EE))
                                                  .withValues(
                                                alpha: lerpDouble(
                                                    0.90, 0.94, t)!,
                                              ),
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: isDark ? 0.12 : 0.92,
                                                ),
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Transform.rotate(
                                                  angle: -0.08,
                                                  child: HugeIcon(
                                                    icon: HugeIcons
                                                        .strokeRoundedSearch01,
                                                    color: scheme.primary,
                                                    size: iconSize,
                                                    strokeWidth: 2.8,
                                                  ),
                                                ),
                                                SizedBox(width: gap),
                                                Expanded(
                                                  child: TextField(
                                                    controller:
                                                        _searchController,
                                                    focusNode: _searchFocusNode,
                                                    textInputAction:
                                                        TextInputAction.search,
                                                    onSubmitted: (_) =>
                                                        _openFirstMatchedSchedule(
                                                            filtered),
                                                    style: ExcelTypography.flex(
                                                      fontSize: fontSize,
                                                      wght: 620,
                                                      wdth: 104,
                                                      rond: 80,
                                                      color: scheme.onSurface,
                                                    ),
                                                    decoration: InputDecoration(
                                                      hintText:
                                                          'Search schedule…',
                                                      hintStyle:
                                                          ExcelTypography.flex(
                                                        fontSize: fontSize,
                                                        wght: 540,
                                                        wdth: 102,
                                                        rond: 80,
                                                        color: scheme
                                                            .onSurfaceVariant
                                                            .withValues(
                                                                alpha: 0.72),
                                                      ),
                                                      border: InputBorder.none,
                                                      isDense: true,
                                                      contentPadding:
                                                          EdgeInsets.zero,
                                                    ),
                                                  ),
                                                ),
                                                if (_searchController
                                                    .text.isNotEmpty)
                                                  GestureDetector(
                                                    onTap: () =>
                                                        _searchController
                                                            .clear(),
                                                    child: Icon(
                                                      Icons.close_rounded,
                                                      size: closeSize,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                              ],
                                            ),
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
                                            barrierColor: Colors.black
                                                .withValues(alpha: 0.16),
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(32),
                                                topRight: Radius.circular(32),
                                              ),
                                            ),
                                            context: context,
                                            builder: (sheetCtx) =>
                                                PredictiveBackWrapper(
                                              style: PredictiveBackStyle.sheet,
                                              onBack: () =>
                                                  Navigator.of(sheetCtx).pop(),
                                              child:
                                                  notificationsModal(sheetCtx),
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
                                                .withValues(
                                              alpha:
                                                  lerpDouble(0.90, 0.94, t)!,
                                            ),
                                            border: Border.all(
                                              color: (isDark
                                                      ? Colors.white
                                                      : Colors.black)
                                                  .withValues(
                                                alpha:
                                                    lerpDouble(0.08, 0.12, t)!,
                                              ),
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Center(
                                            child: HugeIcon(
                                              icon: HugeIcons
                                                  .strokeRoundedNotification02,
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
                          duration: const Duration(milliseconds: 260),
                          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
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
                                        child: _buildFilterChips(),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
                PullToSearchIndicator(
                  progress: _pullSearchProgress,
                  topOffset: topPad + 118,
                  isSearchActive: searchActive,
                  isRefreshing: _isPullRefreshing,
                ),

                // Floating Day 1 | Day 2 | Day 3 connected pill switcher above dock
                BlocSelector<IndexCubit, IndexState, bool>(
                  selector: (s) => s.isNavBarVisible,
                  builder: (context, isNavBarVisible) {
                    return AnimatedPositioned(
                      duration: Duration(milliseconds: isKeyboardOpen ? 0 : 280),
                      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                      left: 0,
                      right: 0,
                      bottom: isKeyboardOpen
                          ? keyboardBottom + 8
                          : (isNavBarVisible
                              ? bottomPad + ExcelSpacing.md + 58
                              : bottomPad + ExcelSpacing.md),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            margin: EdgeInsets.only(
                              left: ExcelSpacing.pageMargin,
                              right: (isKeyboardOpen || !isNavBarVisible)
                                  ? ExcelSpacing.pageMargin
                                  : ExcelSpacing.pageMargin + 88.0,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: ExcelRadius.pill,
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.11),
                                width: 0.8,
                              ),
                            ),
                            child: Container(
                              height: 40,
                              width: double.infinity,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: ExcelRadius.pill,
                                color: (isDark
                                        ? const Color(0xFF2A2931)
                                        : const Color(0xFFDDD4E2))
                                    .withValues(alpha: 0.90),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: isDark ? 0.12 : 0.90,
                                  ),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                    spreadRadius: -4,
                                  ),
                                ],
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final totalTabs = days.length + 1;
                                  final segW =
                                      constraints.maxWidth / totalTabs;
                                  void selectSlotByX(double dx) {
                                    final slot = (dx / segW)
                                        .floor()
                                        .clamp(0, totalTabs - 1);
                                    if (slot != activeSlot) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedDaySlot = slot);
                                      if (slot > 0 && state is CalendarLoaded) {
                                        context.read<CalendarBloc>().add(
                                              SelectDateEvent(
                                                date: days[slot - 1],
                                              ),
                                            );
                                      }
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
                                        duration:
                                            const Duration(milliseconds: 260),
                                        curve: ExcelMotion.easeOut,
                                        left: activeSlot * segW,
                                        top: 0,
                                        bottom: 0,
                                        width: segW,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            borderRadius: ExcelRadius.pill,
                                          ),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: Row(
                                          children: List.generate(
                                            totalTabs,
                                            (slot) {
                                              final active =
                                                  slot == activeSlot;
                                              final label = slot == 0
                                                  ? 'All'
                                                  : (days[slot - 1].isSameDay(
                                                          DateTime.now())
                                                      ? 'Today'
                                                      : 'Day $slot');
                                              return Expanded(
                                                child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () {
                                                    setState(() =>
                                                        _selectedDaySlot =
                                                            slot);
                                                    if (slot > 0 &&
                                                        state
                                                            is CalendarLoaded) {
                                                      context
                                                          .read<CalendarBloc>()
                                                          .add(
                                                            SelectDateEvent(
                                                              date:
                                                                  days[slot - 1],
                                                            ),
                                                          );
                                                    }
                                                  },
                                                  child: Center(
                                                    child: Text(
                                                      label,
                                                      maxLines: 1,
                                                      softWrap: false,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: ExcelTypography
                                                          .labelSm(
                                                        color: active
                                                            ? Colors.white
                                                            : scheme.onSurface,
                                                      ).copyWith(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  );
                                },
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 260),
                            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            child: isKeyboardOpen
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: _buildFilterChips(),
                                  )
                                : const SizedBox(
                                    width: double.infinity,
                                    height: 0,
                                  ),
                          ),
                        ],
                      ),
                    );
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

  Widget _buildFilterChips() {
    final scheme = context.excelColors;

    return RepaintBoundary(
      child: SizedBox(
        height: 28,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: _filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final label = _filters[index];
            final isLikedChip = label == 'Liked';
            final isRegisteredChip = label == 'Registered';
            final isSelected = _filterIndex == index;
            return GestureDetector(
              onTap: () => setState(() => _filterIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: ExcelMotion.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: isSelected
                      ? scheme.primary
                      : (Theme.of(context).brightness == Brightness.dark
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
                      if (isLikedChip) ...[
                        Icon(
                          isSelected
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 12,
                          color: isSelected ? Colors.white : scheme.onSurface,
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (isRegisteredChip) ...[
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
      ),
    );
  }

  Widget _buildScheduleBody(
    CalendarState state,
    List<CalendarEventModel> events,
    double topPad,
    double bottomPad, {
    required double emptyBottomPad,
  }) {
    final scheme = context.excelColors;

    if (state is CalendarLoading && events.isEmpty) {
      return Center(
        child: ExcelMonochromeLoader(
          size: 68,
          color: scheme.primary,
        ),
      );
    }

    if (events.isEmpty) {
      final isLikedOnly = _filters[_filterIndex] == 'Liked';
      return Padding(
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          topPad,
          ExcelSpacing.pageMargin,
          emptyBottomPad,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isLikedOnly
                    ? Icons.favorite_border_rounded
                    : (state is CalendarError
                        ? Icons.cloud_off_rounded
                        : Icons.event_busy_rounded),
                size: 54,
                color: isLikedOnly ? const Color(0xFFE11D48) : scheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                isLikedOnly
                    ? 'NO LIKED EVENTS'
                    : (state is CalendarError
                        ? 'OFFLINE RIGHT NOW'
                        : 'QUIET DAY'),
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
                    ? 'Swipe right on any event in Explore to save it.'
                    : 'No sessions match this filter.',
                textAlign: TextAlign.center,
                style: ExcelTypography.bodyMd(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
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
            _searchController.clear();
            _searchFocusNode.unfocus();
            setState(() {});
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
      child: RepaintBoundary(
        child: ListView.builder(
          key: PageStorageKey<String>('schedule_list_$_selectedDaySlot'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          cacheExtent: 380,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          padding: EdgeInsets.fromLTRB(
            ExcelSpacing.pageMargin - 4,
            topPad,
            ExcelSpacing.pageMargin,
            bottomPad,
          ),
          itemCount: events.length,
          itemBuilder: (context, index) => CalendarCard(
            key: ValueKey('cal-card-${events[index].id}'),
            event: events[index],
            accent: _accentCycle[index % _accentCycle.length],
            showLineBelow: index < events.length - 1,
          ),
        ),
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
  bool isSameDay(DateTime other) {
    return year == other.year && month == other.month && day == other.day;
  }
}

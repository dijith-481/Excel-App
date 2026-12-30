import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/pull_to_search_indicator.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/features/discover/bloc/discover_bloc.dart';
import 'package:excelapp2025/features/discover/bloc/discover_event.dart';
import 'package:excelapp2025/features/discover/bloc/discover_state.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/discover/widgets/discover_card.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fuzzywuzzy/fuzzywuzzy.dart';
import 'package:hugeicons/hugeicons.dart';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DiscoverScreenView();
  }
}

class DiscoverScreenView extends StatefulWidget {
  const DiscoverScreenView({super.key});

  @override
  State<DiscoverScreenView> createState() => _DiscoverScreenViewState();
}

class _DiscoverScreenViewState extends State<DiscoverScreenView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  int _mainTabIndex = 0; // 0 = All, 1 = Events, 2 = Competitions
  int _categoryIndex = 0;
  int _lastFocusTick = 0;
  final ValueNotifier<double> _pullSearchProgress = ValueNotifier<double>(0.0);
  double _lastScrollOffset = 0.0;
  bool _pullSearchArmed = false;
  bool _pullRefreshArmed = false;
  bool _isPullRefreshing = false;
  final PullToSearchGesture _pullGesture = PullToSearchGesture();
  DateTime? _pullSearchFocusedAt;
  // 0.0 (expanded) -> 1.0 (compact), driven 1:1 by scroll pixels with zero full-page rebuild!
  final ValueNotifier<double> _searchShrinkT = ValueNotifier<double>(0.0);
  // Virtualized FLIP position memory: only tracks the ~6-10 visible cards
  final Map<int, int> _lastIndexByEventId = {};
  int _filterGeneration = 0;
  String _lastFilterSignature = '';
  bool _lastKeyboardOpen = false;
  DateTime _lastFilterChangeAt = DateTime.fromMillisecondsSinceEpoch(0);
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  final List<String> _allCategories = [
    'All',
    'Liked',
    'Registered',
    'Workshops',
    'Talks',
    'General',
    'CS-Tech',
    'Gen-Tech',
    'Non-Tech',
  ];
  final List<String> _eventCategories = [
    'All',
    'Liked',
    'Registered',
    'Workshops',
    'Talks',
    'General',
  ];
  final List<String> _competitionCategories = [
    'All',
    'Liked',
    'Registered',
    'CS-Tech',
    'Gen-Tech',
    'Non-Tech',
  ];

  List<String> get _currentCategories {
    if (_mainTabIndex == 0) return _allCategories;
    if (_mainTabIndex == 1) return _eventCategories;
    return _competitionCategories;
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
    _searchController.addListener(_onSearchChanged);
    final bloc = context.read<DiscoverBloc>();
    if (bloc.state is DiscoverInitial || bloc.state is DiscoverError) {
      bloc.add(LoadEventsEvent());
    } else {
      // Trigger silent SWR revalidation without flashing a spinner
      bloc.add(LoadEventsEvent());
    }
  }

  void _onSearchChanged() {
    context.read<DiscoverBloc>().add(
      SearchEventsEvent(query: _searchController.text),
    );
    setState(() {});
  }

  void _updateFilter() {
    final category = _currentCategories[_categoryIndex];
    if (_mainTabIndex == 0 || category == 'Liked' || category == 'Registered') {
      context.read<DiscoverBloc>().add(
        SearchEventsEvent(query: _searchController.text),
      );
      return;
    }
    final type = _mainTabIndex == 1 ? 'events' : 'competitions';
    context.read<DiscoverBloc>().add(
      FilterEventsByCategoryEvent(category: category, type: type),
    );
  }

  List<EventModel> _fuzzyFilter(List<EventModel> source, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return source;
    final tokenSplitter = RegExp(r'[\s_\-]+');

    final scored = <(EventModel, int)>[];
    for (final e in source) {
      final name = e.name.toLowerCase().trim();
      final nameTokens = name.split(tokenSplitter);
      final meta = '${e.category} ${e.eventType} ${e.venue}'
          .toLowerCase()
          .replaceAll('_', ' ');
      final about = e.about.toLowerCase();

      int score = 0;
      if (name == q) {
        score = 1000;
      } else if (name.startsWith(q)) {
        score = 900;
      } else if (nameTokens.any((t) => t.startsWith(q))) {
        score = 820;
      } else if (name.contains(q)) {
        score = 740;
      } else if (meta.contains(q)) {
        score = 550;
      } else if (RegExp(r'\b' + RegExp.escape(q)).hasMatch(about)) {
        score = 450;
      } else if (about.contains(q)) {
        score = 320;
      } else {
        final nameFuzzy = partialRatio(q, name);
        final tokenFuzzy = tokenSetRatio(q, name);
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
    return scored.map((pair) => pair.$1).toList();
  }

  void _openFirstMatchedEvent() {
    // Production UX: close keyboard while keeping the search text intact!
    _searchFocusNode.unfocus();
    final state = context.read<DiscoverBloc>().state;
    final List<EventModel> base =
        (state is DiscoverLoaded && state.filteredEvents.isNotEmpty)
            ? state.filteredEvents
            : (kDebugMode ? _filterPreviewEvents() : const []);
    final matched = _fuzzyFilter(base, _searchController.text);
    if (matched.isEmpty) return;
    final first = matched.first;
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: first.id,
          previewEvent: first,
          routeAnimation: animation,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _scrollController.dispose();
    _searchShrinkT.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _pullSearchProgress.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool _onExploreScroll(ScrollNotification notification) {
    // Only react to the vertical events list itself — ignore nested scrollables!
    if (notification.depth != 0) return false;

    // Dismiss keyboard when scrolling DOWN into the list (not when pulling down
    // at the top so the `Pull to hide` detent stays cleanly in control!).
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
      final bloc = context.read<DiscoverBloc>();
      final done = bloc.stream
          .firstWhere((s) => s is DiscoverLoaded || s is DiscoverError)
          .timeout(const Duration(seconds: 12));
      bloc.add(RefreshEventsEvent());
      await done;
    } catch (_) {
      // Keep cached events if the refresh fails; loader still dismisses cleanly.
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

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = keyboardBottom > 80;

    // Hide main bottom nav dock ONLY when keyboard open state actually flips
    // (avoids scheduling redundant cubit emits on every frame of IME slide!).
    if (isKeyboardOpen != _lastKeyboardOpen) {
      _lastKeyboardOpen = isKeyboardOpen;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final cubit = context.read<IndexCubit>();
        if (cubit.state.navBarIndex == 1 &&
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
        enabled: navBarIndex == 1 && searchActive,
        onProgress: (p) {
          _searchShrinkT.value = p.clamp(0.0, 1.0);
        },
        onCommit: () {
          _searchController.clear();
          _searchFocusNode.unfocus();
          _updateFilter();
          setState(() {});
        },
        child: PopScope(
        canPop: !(navBarIndex == 1 && searchActive),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && navBarIndex == 1 && searchActive) {
            _searchController.clear();
            _searchFocusNode.unfocus();
            _updateFilter();
            setState(() {});
          }
        },
        child: BlocListener<IndexCubit, IndexState>(
      listenWhen: (prev, curr) =>
          curr.exploreSearchFocusTick != prev.exploreSearchFocusTick,
      listener: (context, state) {
        if (state.navBarIndex == 1 &&
            state.exploreSearchFocusTick != _lastFocusTick) {
          _lastFocusTick = state.exploreSearchFocusTick;
          // Toggle cleanly instead of trapping focus as a sticky state!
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
          if (_searchFocusNode.hasFocus) {
            _searchFocusNode.unfocus();
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: Colors.transparent,
          body: AnimatedBuilder(
            animation: _entranceController,
            builder: (context, child) {
              final t = const Cubic(0.22, 1.0, 0.36, 1.0)
                  .transform(_entranceController.value);
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1.0 - t) * 18),
                  child: child,
                ),
              );
            },
            child: Stack(
            fit: StackFit.expand,
            children: [
              // Full-height virtualized list with CONSTANT padding
              // (never re-layouts during IME slide-down -> locked 120fps scroll!).
              Positioned.fill(
                child: _buildEventsList(
                  topPad + 120,
                  bottomPad + 148,
                  emptyBottomPad:
                      bottomPad + (isKeyboardOpen ? keyboardBottom + 96 : 0),
                ),
              ),
              PullToSearchIndicator(
                progress: _pullSearchProgress,
                topOffset: topPad + 118,
                isSearchActive: searchActive,
                isRefreshing: _isPullRefreshing,
              ),

              // Floating top search bar + category chips over a soft fade veil
              // so scrolling cards dissolve smoothly underneath without bleeding!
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
                              padding: EdgeInsets.symmetric(
                                horizontal: hMargin,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: ExcelRadius.pill,
                                        border: Border.all(
                                          color: Colors.black.withValues(
                                            alpha: lerpDouble(0.08, 0.12, t)!,
                                          ),
                                          width: 0.8,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: lerpDouble(0.04, 0.10, t)!,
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
                                            alpha: lerpDouble(0.90, 0.94, t)!,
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
                                                controller: _searchController,
                                                focusNode: _searchFocusNode,
                                                textInputAction:
                                                    TextInputAction.search,
                                                onSubmitted: (_) =>
                                                    _openFirstMatchedEvent(),
                                                style: ExcelTypography.flex(
                                                  fontSize: fontSize,
                                                  wght: 620,
                                                  wdth: 104,
                                                  rond: 80,
                                                  color: scheme.onSurface,
                                                ),
                                                decoration: InputDecoration(
                                                  hintText:
                                                      'Search events, workshops…',
                                                  hintStyle:
                                                      ExcelTypography.flex(
                                                    fontSize: fontSize,
                                                    wght: 540,
                                                    wdth: 102,
                                                    rond: 80,
                                                    color: scheme
                                                        .onSurfaceVariant
                                                        .withValues(alpha: 0.72),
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
                                                    _searchController.clear(),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: closeSize,
                                                  color:
                                                      scheme.onSurfaceVariant,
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
                                            .withValues(
                                          alpha: lerpDouble(0.90, 0.94, t)!,
                                        ),
                                        border: Border.all(
                                          color: (isDark
                                                  ? Colors.white
                                                  : Colors.black)
                                              .withValues(
                                            alpha: lerpDouble(0.08, 0.12, t)!,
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
                                    child: _buildCategoryChips(),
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

              // Keyboard-aware bottom controls (1:1 IME tracking so zero lag!):
              // - Keyboard closed + dock visible: sits cleanly above main dock.
              // - Keyboard closed + dock hidden (scroll down): glides down to dock spot!
              // - Keyboard open: expands smoothly to FULL WIDTH with compact chips directly below it!
              BlocSelector<IndexCubit, IndexState, bool>(
                selector: (state) => state.isNavBarVisible,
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
                        height: isKeyboardOpen ? 44 : 40,
                        width: double.infinity,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: ExcelRadius.pill,
                          color: (isDark
                                  ? const Color(0xFF2A2931)
                                  : const Color(0xFFDDD4E2))
                              .withValues(alpha: 0.90),
                          border: Border.all(
                            color: Colors.white
                                .withValues(alpha: isDark ? 0.12 : 0.90),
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
                            // Proportional segment widths [All: 2, Events: 3, Competitions: 4]
                            // so "Competitions" gets generous, balanced left/right padding!
                            const flexes = [2.0, 3.0, 4.0];
                            const totalFlex = 9.0;
                            final unit = constraints.maxWidth / totalFlex;
                            double leftOffset = 0.0;
                            for (int i = 0; i < _mainTabIndex; i++) {
                              leftOffset += flexes[i] * unit;
                            }
                            final activeWidth = flexes[_mainTabIndex] * unit;

                            void selectByX(double dx) {
                              final u = constraints.maxWidth / totalFlex;
                              final next = dx < 2 * u
                                  ? 0
                                  : (dx < 5 * u ? 1 : 2);
                              if (next != _mainTabIndex) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _mainTabIndex = next;
                                  _categoryIndex = 0;
                                });
                                _updateFilter();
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
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 260),
                                  curve: ExcelMotion.easeOut,
                                  left: leftOffset,
                                  top: 0,
                                  bottom: 0,
                                  width: activeWidth,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      borderRadius: ExcelRadius.pill,
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: Row(
                                    children: [
                                      _segmentTab('All', 0, flex: 2),
                                      _segmentTab('Events', 1, flex: 3),
                                      _segmentTab('Competitions', 2, flex: 4),
                                    ],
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
                              child: _buildCategoryChips(),
                            )
                          : const SizedBox(width: double.infinity, height: 0),
                    ),
                  ],
                ),
                  );
                },
              ),
            ],
          ),
          ),
        ),
      ),
      ),
      ),
    ),
    );
  }

  Widget _segmentTab(String label, int index, {int flex = 1}) {
    final active = _mainTabIndex == index;
    final scheme = context.excelColors;

    return Expanded(
      flex: flex,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            _mainTabIndex = index;
            _categoryIndex = 0;
          });
          _updateFilter();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: ExcelTypography.labelSm(
                color: active ? Colors.white : scheme.onSurface,
              ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    final scheme = context.excelColors;

    return RepaintBoundary(
      child: SizedBox(
        height: 28,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: _currentCategories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final label = _currentCategories[index];
            final isLikedChip = label == 'Liked';
            final isRegisteredChip = label == 'Registered';
            final isSelected = _categoryIndex == index;
            // Zero per-chip BackdropFilter = silky 120fps Home <-> Discover swipe!
            return GestureDetector(
              onTap: () {
                setState(() => _categoryIndex = index);
                _updateFilter();
              },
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

  bool _matchesCategoryChip(EventModel e, String chip) {
    final c = chip.toLowerCase();
    if (c == 'all' || c == 'liked' || c == 'registered') return true;
    final cat = e.category.toLowerCase().trim();
    final type = e.eventType.toLowerCase().trim();
    final needle = c.endsWith('s') ? c.substring(0, c.length - 1) : c;
    return cat == c ||
        cat.contains(needle) ||
        type == c ||
        type.contains(needle);
  }

  List<EventModel> _filterPreviewEvents() {
    final all = _debugPreviewExploreEvents();
    final chip = _currentCategories[_categoryIndex];

    return all.where((e) {
      final isComp = e.eventType.toLowerCase().contains('competition');
      if (_mainTabIndex == 1 && isComp) return false;
      if (_mainTabIndex == 2 && !isComp) return false;
      if (!_matchesCategoryChip(e, chip)) return false;
      return true;
    }).toList();
  }

  Widget _buildEventsList(
    double topPad,
    double bottomPad, {
    required double emptyBottomPad,
  }) {
    final scheme = context.excelColors;
    final filterKey =
        '$_mainTabIndex-$_categoryIndex-${_searchController.text.trim().toLowerCase()}';

    return BlocBuilder<DiscoverBloc, DiscoverState>(
      builder: (context, state) {
        if (state is DiscoverLoading) {
          return Center(
            key: const ValueKey('loading'),
            child: ExcelMonochromeLoader(
              size: 68,
              color: scheme.primary,
            ),
          );
        }

        final selectedChip = _currentCategories[_categoryIndex];
        final isLikedOnly = selectedChip == 'Liked';
        final isRegisteredOnly = selectedChip == 'Registered';
        final favState =
            isLikedOnly ? context.watch<FavoritesBloc>().state : null;
        final profileState =
            isRegisteredOnly ? context.watch<ProfileBloc>().state : null;
        final registeredIds = profileState is ProfileLoaded
            ? profileState.profileModel.registeredEvents
                .map((e) => e.id)
                .toSet()
            : const <int>{};
        final List<EventModel> baseEvents;
        if (state is DiscoverLoaded && state.filteredEvents.isNotEmpty) {
          baseEvents = state.filteredEvents;
        } else if (kDebugMode &&
            (state is DiscoverError || state is DiscoverLoaded) &&
            _filterPreviewEvents().isNotEmpty) {
          baseEvents = _filterPreviewEvents();
        } else {
          baseEvents = const [];
        }

        // Apply active chip + fuzzy search cleanly across ALL views
        final preFiltered = baseEvents.where((e) {
          if (isLikedOnly && !(favState?.isFavorite(e.id) ?? false)) {
            return false;
          }
          if (isRegisteredOnly && !registeredIds.contains(e.id)) return false;
          if (!isLikedOnly &&
              !isRegisteredOnly &&
              !_matchesCategoryChip(e, selectedChip)) {
            return false;
          }
          final isComp = e.eventType.toLowerCase().contains('competition');
          if (_mainTabIndex == 1 && isComp) return false;
          if (_mainTabIndex == 2 && !isComp) return false;
          return true;
        }).toList();
        final events = _fuzzyFilter(preFiltered, _searchController.text);

        if (events.isEmpty) {
          return Padding(
            key: ValueKey('empty-$filterKey-${state is DiscoverError}'),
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
                        : (state is DiscoverError
                            ? Icons.cloud_off_rounded
                            : Icons.search_off_rounded),
                    size: 54,
                    color: isLikedOnly
                        ? const Color(0xFFE11D48)
                        : scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isLikedOnly
                        ? 'NO LIKED EVENTS'
                        : (state is DiscoverError
                            ? 'OFFLINE RIGHT NOW'
                            : 'NOTHING FOUND'),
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
                        ? 'Swipe right on any event to save it here.'
                        : (state is DiscoverError
                            ? 'Check your connection and try again.'
                            : 'Try a different keyword or filter.'),
                    textAlign: TextAlign.center,
                    style: ExcelTypography.bodyMd(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Snapshot previous positions whenever filter/search changes so matching
        // visible cards glide smoothly from old slot -> new slot while keeping
        // ListView.builder 100% virtualized for 100+ events!
        final sig = '$filterKey|${events.map((e) => e.id).join(',')}';
        final Map<int, int> prevPositions = Map<int, int>.from(_lastIndexByEventId);
        if (sig != _lastFilterSignature) {
          _lastFilterSignature = sig;
          _filterGeneration++;
          _lastFilterChangeAt = DateTime.now();
          _lastIndexByEventId.clear();
          for (int i = 0; i < events.length; i++) {
            _lastIndexByEventId[events[i].id] = i;
          }
        }
        // Only animate FLIP glide right after an actual filter/search change —
        // NEVER animate recycled cards during fast scrolling!
        final bool shouldAnimateFlip =
            DateTime.now().difference(_lastFilterChangeAt).inMilliseconds < 420 &&
            _filterGeneration > 1;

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
              final active = _searchFocusNode.hasFocus ||
                  _searchController.text.isNotEmpty;
              if (active) {
                _searchController.clear();
                _searchFocusNode.unfocus();
                _updateFilter();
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
          onNotification: _onExploreScroll,
          child: RepaintBoundary(
            child: ListView.builder(
              key: const PageStorageKey<String>('discover_events_list'),
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              cacheExtent: 380,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              padding: EdgeInsets.fromLTRB(
                ExcelSpacing.pageMargin,
                topPad,
                ExcelSpacing.pageMargin,
                bottomPad,
              ),
              itemCount: events.length,
              itemBuilder: (context, index) {
                final event = events[index];
                final card = DiscoverCard(
                  key: ValueKey('ev-${event.id}'),
                  event: event,
                );
                if (!shouldAnimateFlip) return card;

                final prevIdx = prevPositions[event.id];
                final double deltaY = prevIdx != null
                    ? ((prevIdx - index) * 148.0).clamp(-360.0, 360.0)
                    : 20.0;
                final bool isNew = prevIdx == null;

                return _VirtualizedFlipCard(
                  key: ValueKey('ev-${event.id}'),
                  initialOffsetY: deltaY,
                  fadeIn: isNew,
                  child: card,
                );
              },
            ),
          ),
        ),
        );
      },
    );
  }
}

/// GPU-only FLIP glide wrapper used inside a virtualized `ListView.builder`:
/// - Moving cards glide from their previous slot to their new slot (`Transform.translate`).
/// - Newly appearing cards gently fade & rise into place.
/// - Zero offscreen widgets mounted -> stays 120fps with 100+ or 1,000+ events.
class _VirtualizedFlipCard extends StatelessWidget {
  final double initialOffsetY;
  final bool fadeIn;
  final Widget child;

  const _VirtualizedFlipCard({
    super.key,
    required this.initialOffsetY,
    required this.fadeIn,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!fadeIn && initialOffsetY == 0.0) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 1.0, end: 0.0),
      duration: Duration(milliseconds: fadeIn ? 260 : 320),
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      child: child,
      builder: (context, t, inner) {
        final content = Transform.translate(
          offset: Offset(0, initialOffsetY * t),
          child: inner,
        );
        if (!fadeIn) return content;
        return Opacity(
          opacity: (1.0 - t).clamp(0.0, 1.0),
          child: content,
        );
      },
    );
  }
}

List<EventModel> _debugPreviewExploreEvents() {
  final now = DateTime.now();
  return [
    EventModel(
      id: 101,
      name: 'Decode the Die',
      icon: 'assets/images/event_art_magenta.jpg',
      eventType: 'competition',
      category: 'CS-Tech',
      venue: 'CCF',
      needRegistration: true,
      day: 1,
      datetime: now.add(const Duration(days: 1, hours: 2)),
      prizeMoney: 4000,
      about: 'VLSI reverse-engineering challenge',
      eventHead1Id: null,
      eventHead1: null,
      isTeam: true,
      eventHead2Id: null,
      eventHead2: null,
    ),
    EventModel(
      id: 102,
      name: 'CyberQuest',
      icon: 'assets/images/event_art_teal.jpg',
      eventType: 'event',
      category: 'Workshops',
      venue: 'SDPK',
      needRegistration: true,
      day: 1,
      datetime: now.add(const Duration(days: 2, hours: 3)),
      prizeMoney: 0,
      about: 'Full-day offensive security workshop',
      eventHead1Id: null,
      eventHead1: null,
      isTeam: false,
      eventHead2Id: null,
      eventHead2: null,
    ),
    EventModel(
      id: 103,
      name: 'Headstart 2.0',
      icon: 'assets/images/event_art_coral.jpg',
      eventType: 'event',
      category: 'General',
      venue: 'MEC',
      needRegistration: true,
      day: 2,
      datetime: now.add(const Duration(days: 3, hours: 1)),
      prizeMoney: 0,
      about: '10K Mini-Marathon across Kochi',
      eventHead1Id: null,
      eventHead1: null,
      isTeam: false,
      eventHead2Id: null,
      eventHead2: null,
    ),
    EventModel(
      id: 104,
      name: 'Remap 2.0',
      icon: 'assets/images/event_art_violet.jpg',
      eventType: 'event',
      category: 'Talks',
      venue: 'Auditorium',
      needRegistration: true,
      day: 2,
      datetime: now.add(const Duration(days: 3, hours: 6)),
      prizeMoney: 0,
      about: 'Keynote drops and live hardware demos',
      eventHead1Id: null,
      eventHead1: null,
      isTeam: false,
      eventHead2Id: null,
      eventHead2: null,
    ),
    EventModel(
      id: 105,
      name: 'RoboWars',
      icon: 'assets/images/event_art_emerald.jpg',
      eventType: 'competition',
      category: 'Gen-Tech',
      venue: 'Amphitheatre',
      needRegistration: true,
      day: 3,
      datetime: now.add(const Duration(days: 4, hours: 5)),
      prizeMoney: 25000,
      about: 'Heavyweight combat robotics arena',
      eventHead1Id: null,
      eventHead1: null,
      isTeam: true,
      eventHead2Id: null,
      eventHead2: null,
    ),
  ];
}

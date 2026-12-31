import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/utils/event_search.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/core/widgets/expressive_swipe_group.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/widgets/pull_to_search_indicator.dart';
import 'package:excelapp2025/features/discover/bloc/discover_bloc.dart';
import 'package:excelapp2025/features/discover/bloc/discover_event.dart';
import 'package:excelapp2025/features/discover/bloc/discover_state.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/discover/widgets/discover_card.dart';
import 'package:excelapp2025/features/discover/widgets/discover_filter_sheet.dart';
import 'package:excelapp2025/features/event_detail/data/repository/team_result_repo.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) => const DiscoverScreenView();
}

class DiscoverScreenView extends StatefulWidget {
  const DiscoverScreenView({super.key});

  @override
  State<DiscoverScreenView> createState() => _DiscoverScreenViewState();
}

class _DiscoverScreenViewState extends State<DiscoverScreenView> {
  static const List<String> _fallbackAllCategories = [
    'All',
    'Liked',
    'Registered',
    'Workshop',
    'Talk',
    'General',
    'Conference',
    'CS Tech',
    'Gen Tech',
    'Non Tech',
    'Other',
  ];
  static const List<String> _fallbackEventCategories = [
    'All',
    'Liked',
    'Registered',
    'Workshop',
    'Talk',
    'General',
    'Conference',
  ];
  static const List<String> _fallbackCompetitionCategories = [
    'All',
    'Liked',
    'Registered',
    'CS Tech',
    'Gen Tech',
    'Non Tech',
    'Other',
  ];

  int _mainTabIndex = 0; // 0 = All, 1 = Events, 2 = Competitions
  int _categoryIndex = 0;
  int _lastFocusTick = 0;
  DiscoverFilterOptions _filterOptions = DiscoverFilterOptions.empty;
  Set<int> _resultsOutIds = TeamResultRepo.getCachedResultsOutIds();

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

  // Memoized filter pipeline (skips O(N) fuzzy search on unrelated rebuilds)
  List<EventModel>? _lastSourceRef;
  List<EventModel>? _lastChipsSourceRef;
  int _lastChipsTab = -1;
  List<String> _cachedCategories = _fallbackAllCategories;
  String _lastQuery = '';
  int _lastTab = -1;
  int _lastCat = -1;
  DiscoverFilterOptions _lastFilterOptions = DiscoverFilterOptions.empty;
  Set<int>? _lastFavRef;
  int _lastRegLen = -1;
  int _lastResultsLen = -1;
  List<EventModel> _cachedEvents = const [];

  List<String> _categoriesFor(List<EventModel> source) {
    if (identical(source, _lastChipsSourceRef) &&
        _mainTabIndex == _lastChipsTab) {
      return _cachedCategories;
    }
    _lastChipsSourceRef = source;
    _lastChipsTab = _mainTabIndex;

    if (source.isEmpty) {
      _cachedCategories = _mainTabIndex == 0
          ? _fallbackAllCategories
          : (_mainTabIndex == 1
              ? _fallbackEventCategories
              : _fallbackCompetitionCategories);
      return _cachedCategories;
    }

    final chips = <String>['All', 'Liked', 'Registered'];
    final types = <String>{};
    final cats = <String>{};

    for (final e in source) {
      final isComp = e.eventType.toLowerCase().trim() == 'competition';
      if (_mainTabIndex == 1 && isComp) continue;
      if (_mainTabIndex == 2 && !isComp) continue;

      final t = e.eventType.toLowerCase().trim();
      final c = e.category.toLowerCase().trim();
      if (t.isNotEmpty && t != 'competition') types.add(t);
      if (c.isNotEmpty) cats.add(c);
    }

    if (_mainTabIndex == 0 || _mainTabIndex == 1) {
      const preferredTypes = ['workshop', 'talk', 'general', 'conference'];
      for (final t in preferredTypes) {
        if (types.contains(t)) chips.add(formatApiEventType(t));
      }
      for (final t in types) {
        if (!preferredTypes.contains(t)) chips.add(formatApiEventType(t));
      }
    }

    if (_mainTabIndex == 0 || _mainTabIndex == 2) {
      const preferredCats = ['cs_tech', 'general_tech', 'non_tech', 'other'];
      for (final c in preferredCats) {
        if (cats.contains(c)) chips.add(formatApiCategory(c));
      }
      for (final c in cats) {
        if (!preferredCats.contains(c)) chips.add(formatApiCategory(c));
      }
    }

    _cachedCategories = List<String>.unmodifiable(chips);
    return _cachedCategories;
  }

  List<String> get _currentCategories => _cachedCategories;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(_onFocusChanged);
    context.read<DiscoverBloc>().add(LoadEventsEvent());
    _loadResultsOutIds();
  }

  Future<void> _loadResultsOutIds() async {
    final ids = await TeamResultRepo.fetchResultsOutIds();
    if (!mounted) return;
    if (ids.length != _resultsOutIds.length ||
        !ids.containsAll(_resultsOutIds)) {
      setState(() => _resultsOutIds = ids);
    }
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

  bool _matchesCategoryChip(EventModel e, String chip) {
    final c = chip.toLowerCase().trim();
    if (c == 'all' || c == 'liked' || c == 'registered') return true;
    final catLabel = formatApiCategory(e.category).toLowerCase().trim();
    final typeLabel = formatApiEventType(e.eventType).toLowerCase().trim();
    final catRaw = e.category.toLowerCase().trim();
    final typeRaw = e.eventType.toLowerCase().trim();

    if (c == 'gen tech' || c == 'gen-tech' || c == 'general_tech') {
      return catRaw == 'general_tech' || catLabel == 'gen tech';
    }
    if (c == 'cs tech' || c == 'cs-tech' || c == 'cs_tech') {
      return catRaw == 'cs_tech' || catLabel == 'cs tech';
    }
    if (c == 'non tech' || c == 'non-tech' || c == 'non_tech') {
      return catRaw == 'non_tech' || catLabel == 'non tech';
    }
    return catLabel == c || typeLabel == c || catRaw == c || typeRaw == c;
  }

  List<EventModel> _computeFilteredEvents(
    List<EventModel> source,
    Set<int> favIds,
    Set<int> registeredIds,
  ) {
    final categories = _categoriesFor(source);
    final safeCatIdx = _categoryIndex.clamp(0, categories.length - 1);
    final query = _searchController.text.trim().toLowerCase();
    final selectedChip = categories[safeCatIdx];
    final isLikedOnly = selectedChip == 'Liked';
    final isRegisteredOnly = selectedChip == 'Registered';

    if (identical(source, _lastSourceRef) &&
        query == _lastQuery &&
        _mainTabIndex == _lastTab &&
        safeCatIdx == _lastCat &&
        _filterOptions == _lastFilterOptions &&
        _resultsOutIds.length == _lastResultsLen &&
        (!isLikedOnly || identical(favIds, _lastFavRef)) &&
        (!isRegisteredOnly || registeredIds.length == _lastRegLen)) {
      return _cachedEvents;
    }

    _lastSourceRef = source;
    _lastQuery = query;
    _lastTab = _mainTabIndex;
    _lastCat = safeCatIdx;
    _lastFilterOptions = _filterOptions;
    _lastFavRef = favIds;
    _lastRegLen = registeredIds.length;
    _lastResultsLen = _resultsOutIds.length;

    final preFiltered = <EventModel>[];
    for (final e in source) {
      if (isLikedOnly && !favIds.contains(e.id)) continue;
      if (isRegisteredOnly && !registeredIds.contains(e.id)) continue;
      if (!isLikedOnly &&
          !isRegisteredOnly &&
          !_matchesCategoryChip(e, selectedChip)) {
        continue;
      }
      final isComp = e.eventType.toLowerCase().contains('competition');
      if (_mainTabIndex == 1 && isComp) continue;
      if (_mainTabIndex == 2 && !isComp) continue;
      if (!_filterOptions.matches(e, resultsOutIds: _resultsOutIds)) continue;
      preFiltered.add(e);
    }

    if (query.isEmpty) {
      _cachedEvents = preFiltered;
      return _cachedEvents;
    }

    // Hoisted RegExp compiled ONCE per query instead of once per event!
    final wordBoundaryRe = RegExp(r'\b' + RegExp.escape(query));
    final scored = <(EventModel, int)>[];

    for (final e in preFiltered) {
      final score = EventSearch.scoreEvent(
        e,
        query,
        wordBoundaryRe: wordBoundaryRe,
      );
      if (score > 0) scored.add((e, score));
    }

    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      if (cmp != 0) return cmp;
      return a.$1.name.length.compareTo(b.$1.name.length);
    });

    _cachedEvents = scored.map((pair) => pair.$1).toList(growable: false);
    return _cachedEvents;
  }

  void _openFilterSheet() {
    HapticFeedback.selectionClick();
    final state = context.read<DiscoverBloc>().state;
    final allEvents = state is DiscoverLoaded
        ? state.events
        : (kDebugMode ? _debugPreviewExploreEvents : const <EventModel>[]);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.24),
      builder: (sheetCtx) => PredictiveBackWrapper(
        style: PredictiveBackStyle.sheet,
        onBack: () => Navigator.of(sheetCtx).pop(),
        child: DiscoverFilterSheet(
          initial: _filterOptions,
          allEvents: allEvents,
          resultsOutIds: _resultsOutIds,
          onApply: (next) => setState(() => _filterOptions = next),
        ),
      ),
    );
  }

  void _openFirstMatchedEvent() {
    _searchFocusNode.unfocus();
    if (_cachedEvents.isEmpty) return;
    final first = _cachedEvents.first;
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: first.id,
          previewEvent: first,
          routeAnimation: animation,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  bool _onExploreScroll(ScrollNotification notification) {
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
      final bloc = context.read<DiscoverBloc>();
      final done = bloc.stream
          .firstWhere((s) => s is DiscoverLoaded || s is DiscoverError)
          .timeout(const Duration(seconds: 12));
      bloc.add(RefreshEventsEvent());
      await done;
    } catch (_) {
      // Keep cached events if refresh fails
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

  void _onMainTabChanged(int next) {
    if (next == _mainTabIndex) return;
    setState(() {
      _mainTabIndex = next;
      _categoryIndex = 0;
    });
  }

  void _onCategoryChanged(int index) {
    if (index == _categoryIndex) return;
    setState(() => _categoryIndex = index);
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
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
        enabled: navBarIndex == 1 && searchActive,
        onProgress: (p) => _searchShrinkT.value = p.clamp(0.0, 1.0),
        onCommit: () {
          context.read<IndexCubit>().markBackHandledByChild();
          _clearSearch();
        },
        child: PopScope(
          canPop: !(navBarIndex == 1 && searchActive),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && navBarIndex == 1 && searchActive) {
              context.read<IndexCubit>().markBackHandledByChild();
              _clearSearch();
            }
          },
          child: BlocListener<IndexCubit, IndexState>(
            listenWhen: (prev, curr) =>
                curr.exploreSearchFocusTick != prev.exploreSearchFocusTick,
            listener: (context, state) {
              if (state.navBarIndex == 1 &&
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
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Constant-padding virtualized list (never rebuilds on IME slide!)
                    Positioned.fill(
                      child: _buildEventsList(topPad + 120, bottomPad + 148),
                    ),

                    ValueListenableBuilder<bool>(
                      valueListenable: _isRefreshingNotifier,
                      builder: (_, isRefreshing, __) => PullToSearchIndicator(
                        progress: _pullSearchProgress,
                        topOffset: topPad + 118,
                        isSearchActive: searchActive,
                        isRefreshing: isRefreshing,
                      ),
                    ),

                    // Top search header (isolates its own viewInsetsOf!)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _DiscoverTopHeader(
                        scheme: scheme,
                        isDark: isDark,
                        topPad: topPad,
                        searchShrinkT: _searchShrinkT,
                        hasSearchText: _hasSearchText,
                        searchController: _searchController,
                        searchFocusNode: _searchFocusNode,
                        onSubmitted: _openFirstMatchedEvent,
                        categories: _currentCategories,
                        selectedCategoryIndex: _categoryIndex,
                        onCategorySelected: _onCategoryChanged,
                        activeFilterCount: _filterOptions.activeCount,
                        onOpenFilters: _openFilterSheet,
                      ),
                    ),

                    // Bottom floating controls (isolates its own viewInsetsOf!)
                    _DiscoverBottomControls(
                      scheme: scheme,
                      isDark: isDark,
                      bottomPad: bottomPad,
                      mainTabIndex: _mainTabIndex,
                      categories: _currentCategories,
                      selectedCategoryIndex: _categoryIndex,
                      onMainTabChanged: _onMainTabChanged,
                      onCategorySelected: _onCategoryChanged,
                      activeFilterCount: _filterOptions.activeCount,
                      onOpenFilters: _openFilterSheet,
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

  Widget _buildEventsList(double topPad, double bottomPad) {
    final scheme = context.excelColors;

    return BlocBuilder<DiscoverBloc, DiscoverState>(
      builder: (context, state) {
        if (state is DiscoverLoading) {
          return Center(
            child: ExcelMonochromeLoader(size: 68, color: scheme.primary),
          );
        }

        final List<EventModel> baseEvents;
        if (state is DiscoverLoaded && state.events.isNotEmpty) {
          baseEvents = state.events;
        } else if (kDebugMode &&
            (state is DiscoverError || state is DiscoverLoaded)) {
          baseEvents = _debugPreviewExploreEvents;
        } else {
          baseEvents = const [];
        }

        final categories = _categoriesFor(baseEvents);
        final safeIdx = _categoryIndex.clamp(0, categories.length - 1);
        final selectedChip = categories[safeIdx];
        final isLikedOnly = selectedChip == 'Liked';
        final isRegisteredOnly = selectedChip == 'Registered';

        // Only subscribe to Favorites / Profile streams when those filter chips are active
        Widget buildFilteredList(Set<int> favIds, Set<int> regIds) {
          final events = _computeFilteredEvents(baseEvents, favIds, regIds);

          if (events.isEmpty) {
            return _DiscoverEmptyState(
              topPad: topPad,
              bottomPad: bottomPad,
              isLikedOnly: isLikedOnly,
              isError: state is DiscoverError,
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
                final active = _searchFocusNode.hasFocus ||
                    _searchController.text.isNotEmpty;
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
              onNotification: _onExploreScroll,
              child: ListView.builder(
                key: const PageStorageKey<String>('discover_events_list'),
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                cacheExtent: 600,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                padding: EdgeInsets.fromLTRB(
                  ExcelSpacing.pageMargin,
                  topPad,
                  ExcelSpacing.pageMargin,
                  bottomPad,
                ),
                itemCount: events.length,
                itemBuilder: (context, index) {
                  final event = events[index];
                  return DiscoverCard(
                    key: ValueKey<int>(event.id),
                    event: event,
                    index: index,
                    totalCount: events.length,
                    swipeCoordinator: _swipeCoordinator,
                    hasResults: _resultsOutIds.contains(event.id),
                  );
                },
              ),
            ),
          );
        }

        if (isLikedOnly) {
          return BlocSelector<FavoritesBloc, FavoritesState, Set<int>>(
            selector: (s) => s.favoriteIds,
            builder: (_, favIds) => buildFilteredList(favIds, const {}),
          );
        }
        if (isRegisteredOnly) {
          return BlocSelector<ProfileBloc, ProfileState, Set<int>>(
            selector: (s) => s is ProfileLoaded
                ? s.profileModel.registeredEvents.map((e) => e.id).toSet()
                : const {},
            builder: (_, regIds) => buildFilteredList(const {}, regIds),
          );
        }
        return buildFilteredList(const {}, const {});
      },
    );
  }
}

class _DiscoverTopHeader extends StatelessWidget {
  final ColorScheme scheme;
  final bool isDark;
  final double topPad;
  final ValueNotifier<double> searchShrinkT;
  final ValueNotifier<bool> hasSearchText;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onSubmitted;
  final List<String> categories;
  final int selectedCategoryIndex;
  final ValueChanged<int> onCategorySelected;
  final int activeFilterCount;
  final VoidCallback onOpenFilters;

  const _DiscoverTopHeader({
    required this.scheme,
    required this.isDark,
    required this.topPad,
    required this.searchShrinkT,
    required this.hasSearchText,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSubmitted,
    required this.categories,
    required this.selectedCategoryIndex,
    required this.onCategorySelected,
    required this.activeFilterCount,
    required this.onOpenFilters,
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
                                        hintText: 'Search events, workshops…',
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
                            child: _DiscoverCategoryChips(
                              categories: categories,
                              selectedIndex: selectedCategoryIndex,
                              onSelected: onCategorySelected,
                              activeFilterCount: activeFilterCount,
                              onOpenFilters: onOpenFilters,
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

class _DiscoverBottomControls extends StatefulWidget {
  final ColorScheme scheme;
  final bool isDark;
  final double bottomPad;
  final int mainTabIndex;
  final List<String> categories;
  final int selectedCategoryIndex;
  final ValueChanged<int> onMainTabChanged;
  final ValueChanged<int> onCategorySelected;
  final int activeFilterCount;
  final VoidCallback onOpenFilters;

  const _DiscoverBottomControls({
    required this.scheme,
    required this.isDark,
    required this.bottomPad,
    required this.mainTabIndex,
    required this.categories,
    required this.selectedCategoryIndex,
    required this.onMainTabChanged,
    required this.onCategorySelected,
    required this.activeFilterCount,
    required this.onOpenFilters,
  });

  @override
  State<_DiscoverBottomControls> createState() =>
      _DiscoverBottomControlsState();
}

class _DiscoverBottomControlsState extends State<_DiscoverBottomControls> {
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
        if (cubit.state.navBarIndex == 1 &&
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
                  height: isKeyboardOpen ? 44 : 40,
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
                      const flexes = [2.0, 3.0, 4.0];
                      const totalFlex = 9.0;
                      final unit = constraints.maxWidth / totalFlex;
                      double leftOffset = 0.0;
                      for (int i = 0; i < widget.mainTabIndex; i++) {
                        leftOffset += flexes[i] * unit;
                      }
                      final activeWidth = flexes[widget.mainTabIndex] * unit;

                      void selectByX(double dx) {
                        final u = constraints.maxWidth / totalFlex;
                        final next = dx < 2 * u ? 0 : (dx < 5 * u ? 1 : 2);
                        if (next != widget.mainTabIndex) {
                          HapticFeedback.selectionClick();
                          widget.onMainTabChanged(next);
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
                              duration: const Duration(milliseconds: 240),
                              curve: ExcelMotion.easeOut,
                              left: leftOffset,
                              top: 0,
                              bottom: 0,
                              width: activeWidth,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: widget.scheme.primary,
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
                          child: _DiscoverCategoryChips(
                            categories: widget.categories,
                            selectedIndex: widget.selectedCategoryIndex,
                            onSelected: widget.onCategorySelected,
                            activeFilterCount: widget.activeFilterCount,
                            onOpenFilters: widget.onOpenFilters,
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

  Widget _segmentTab(String label, int index, {int flex = 1}) {
    final active = widget.mainTabIndex == index;
    return Expanded(
      flex: flex,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onMainTabChanged(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: ExcelTypography.labelSm(
                color: active ? Colors.white : widget.scheme.onSurface,
              ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoverCategoryChips extends StatelessWidget {
  final List<String> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final int activeFilterCount;
  final VoidCallback onOpenFilters;

  const _DiscoverCategoryChips({
    required this.categories,
    required this.selectedIndex,
    required this.onSelected,
    required this.activeFilterCount,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasFilters = activeFilterCount > 0;

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          if (index == 0) {
            return GestureDetector(
              onTap: onOpenFilters,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: ExcelMotion.easeOut,
                padding: EdgeInsets.symmetric(
                  horizontal: hasFilters ? 10 : 9,
                ),
                decoration: BoxDecoration(
                  color: hasFilters
                      ? scheme.primary
                      : (isDark
                              ? const Color(0xFF2A2931)
                              : const Color(0xFFE7DFEC))
                          .withValues(alpha: 0.90),
                  borderRadius: ExcelRadius.pill,
                  border: Border.all(
                    color: hasFilters
                        ? Colors.white.withValues(alpha: 0.24)
                        : Colors.black.withValues(alpha: 0.09),
                    width: 0.8,
                  ),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 14,
                        color: hasFilters ? Colors.white : scheme.onSurface,
                      ),
                      if (hasFilters) ...[
                        const SizedBox(width: 4),
                        Text(
                          '$activeFilterCount',
                          style: ExcelTypography.labelSm(color: Colors.white)
                              .copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }

          final chipIndex = index - 1;
          final label = categories[chipIndex];
          final isSelected = selectedIndex == chipIndex;
          return GestureDetector(
            onTap: () => onSelected(chipIndex),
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

class _DiscoverEmptyState extends StatelessWidget {
  final double topPad;
  final double bottomPad;
  final bool isLikedOnly;
  final bool isError;

  const _DiscoverEmptyState({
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
                      : Icons.search_off_rounded),
              size: 54,
              color: isLikedOnly ? const Color(0xFFE11D48) : scheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isLikedOnly
                  ? 'NO LIKED EVENTS'
                  : (isError ? 'OFFLINE RIGHT NOW' : 'NOTHING FOUND'),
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
                  ? 'Swipe left on any event to save it here.'
                  : (isError
                      ? 'Check your connection and try again.'
                      : 'Try a different keyword or filter.'),
              textAlign: TextAlign.center,
              style: ExcelTypography.bodyMd(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

final List<EventModel> _debugPreviewExploreEvents = [
  EventModel(
    id: 101,
    name: 'Decode the Die',
    icon: 'assets/images/event_art_magenta.jpg',
    eventType: 'competition',
    category: 'CS-Tech',
    venue: 'CCF',
    needRegistration: true,
    day: 1,
    datetime: DateTime.now().add(const Duration(days: 1, hours: 2)),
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
    datetime: DateTime.now().add(const Duration(days: 2, hours: 3)),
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
    datetime: DateTime.now().add(const Duration(days: 3, hours: 1)),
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
    datetime: DateTime.now().add(const Duration(days: 3, hours: 6)),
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
    datetime: DateTime.now().add(const Duration(days: 4, hours: 5)),
    prizeMoney: 25000,
    about: 'Heavyweight combat robotics arena',
    eventHead1Id: null,
    eventHead1: null,
    isTeam: true,
    eventHead2Id: null,
    eventHead2: null,
  ),
];

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/theme_cubit.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/pull_to_search_indicator.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/features/discover/bloc/discover_bloc.dart';
import 'package:excelapp2025/features/discover/bloc/discover_state.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/discover/widgets/discover_card.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/data/models/profile_model.dart';
import 'package:excelapp2025/features/profile/view/create_acc_screen.dart';
import 'package:excelapp2025/features/profile/view/show_profile.dart';
import 'package:excelapp2025/features/profile/widgets/dialogue_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

class ProfileScreenMainView extends StatefulWidget {
  const ProfileScreenMainView({super.key});

  @override
  State<ProfileScreenMainView> createState() => _ProfileScreenMainViewState();
}

class _ProfileScreenMainViewState extends State<ProfileScreenMainView> {
  void _confirmLogout(BuildContext context) {
    showModalBottomSheet<void>(
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.16),
      context: context,
      builder: (sheetCtx) => PredictiveBackWrapper(
        style: PredictiveBackStyle.sheet,
        onBack: () => Navigator.of(sheetCtx).pop(),
        child: DialogueSheet(
          title: 'Sign out?',
          description:
              'Are you sure you want to sign out of your Excel 2026 account?',
          primaryActionText: 'Sign Out',
          secondaryActionText: 'Cancel',
          onPrimaryAction: () {
            context.read<ProfileBloc>().add(LogoutProfileRoutine());
            Navigator.of(sheetCtx).pop();
          },
          onSecondaryAction: () => Navigator.of(sheetCtx).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is ProfileLoading) {
          return Center(
            child: ExcelMonochromeLoader(
              size: 68,
              color: scheme.primary,
            ),
          );
        }

        if (state is ProfileLoaded) {
          final isIncomplete =
              state.profileModel.institutionName == 'Unknown' ||
                  state.profileModel.institutionName == 'Unknown Institution' ||
                  state.profileModel.gender == 'Not Specified' ||
                  state.profileModel.mobileNumber == 'Not Provided';

          if (isIncomplete) {
            return SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ExcelSpacing.pageMargin,
                  24,
                  ExcelSpacing.pageMargin,
                  bottomPad + 104,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _FrostedCircleIcon(
                          icon: HugeIcons.strokeRoundedLogout03,
                          onTap: () => _confirmLogout(context),
                        ),
                      ],
                    ),
                    const Spacer(flex: 2),
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedUserEdit01,
                      color: scheme.primary,
                      size: 40,
                      strokeWidth: 2.2,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'COMPLETE\nYOUR PROFILE',
                      style: ExcelTypography.flex(
                        fontSize: 44,
                        wght: 950,
                        wdth: 118,
                        rond: 100,
                        slnt: -9,
                        letterSpacing: -1.8,
                        height: 0.94,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Add your college and contact details once to unlock one-tap registrations and your Excel 2026 event pass.',
                      style: ExcelTypography.bodyMd(
                        color: scheme.onSurfaceVariant,
                      ).copyWith(fontSize: 16, height: 1.48),
                    ),
                    const Spacer(flex: 3),
                    Material(
                      color: scheme.primary,
                      borderRadius: ExcelRadius.pill,
                      child: InkWell(
                        borderRadius: ExcelRadius.pill,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: context.read<ProfileBloc>(),
                                child: const CreateAccScreen(
                                  mode: CreateAccMode.CREATE,
                                ),
                              ),
                            ),
                          );
                        },
                        child: SizedBox(
                          height: 60,
                          width: double.infinity,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Complete Profile',
                                style: ExcelTypography.flex(
                                  fontSize: 18,
                                  wght: 860,
                                  wdth: 108,
                                  rond: 95,
                                  slnt: -3,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const HugeIcon(
                                icon: HugeIcons.strokeRoundedArrowRight02,
                                color: Colors.white,
                                size: 22,
                                strokeWidth: 2.2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return BasicProfileDetails(
            profile: state.profileModel,
            onLogout: () => _confirmLogout(context),
          );
        }

        if (state is ProfileError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ExcelSpacing.pageMargin,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedWifiOff01,
                    size: 52,
                    color: scheme.primary,
                    strokeWidth: 1.8,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.bodyMd(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<ProfileBloc>().add(LoadProfileData()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return Center(
          child: ElevatedButton(
            onPressed: () => context.read<ProfileBloc>().add(LoadProfileData()),
            child: const Text('Load Profile'),
          ),
        );
      },
    );
  }
}

class _FrostedCircleIcon extends StatelessWidget {
  final List<List<dynamic>> icon;
  final VoidCallback onTap;

  const _FrostedCircleIcon({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark
          ? const Color(0xFF201F26).withValues(alpha: 0.84)
          : Colors.white.withValues(alpha: 0.88),
      shape: CircleBorder(
        side: BorderSide(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.14 : 0.08,
          ),
          width: 0.8,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: HugeIcon(
              icon: icon,
              color: scheme.onSurface,
              size: 18,
              strokeWidth: 1.9,
            ),
          ),
        ),
      ),
    );
  }
}

class BasicProfileDetails extends StatefulWidget {
  final ProfileModel profile;
  final VoidCallback onLogout;

  const BasicProfileDetails({
    super.key,
    required this.profile,
    required this.onLogout,
  });

  @override
  State<BasicProfileDetails> createState() => _BasicProfileDetailsState();
}

class _BasicProfileDetailsState extends State<BasicProfileDetails> {
  int _tabIndex = 0;
  bool _isExpanded = false;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ValueNotifier<double> _pullSearchProgress = ValueNotifier<double>(0.0);
  String _searchQuery = '';
  bool _isSearchFocused = false;
  bool _pullSearchArmed = false;
  bool _pullRefreshArmed = false;
  bool _isPullRefreshing = false;
  final PullToSearchGesture _pullGesture = PullToSearchGesture();
  int _lastFocusTick = 0;

  @override
  void initState() {
    super.initState();
    _lastFocusTick = context.read<IndexCubit>().state.exploreSearchFocusTick;
    _searchFocusNode.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    final focused = _searchFocusNode.hasFocus;
    if (focused != _isSearchFocused) {
      setState(() {
        _isSearchFocused = focused;
        if (focused && _isExpanded) _isExpanded = false;
      });
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _scrollController.dispose();
    _searchController.dispose();
    _pullSearchProgress.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _focusSearch() {
    HapticFeedback.selectionClick();
    if (_isExpanded) {
      setState(() => _isExpanded = false);
    }
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  Future<void> _runPullRefresh() async {
    if (_isPullRefreshing) return;
    final started = DateTime.now();
    _pullGesture.reset();
    setState(() => _isPullRefreshing = true);
    HapticFeedback.mediumImpact();
    try {
      final bloc = context.read<ProfileBloc>();
      final done = bloc.stream
          .firstWhere(
            (s) =>
                s is ProfileLoaded ||
                s is ProfileSignedOut ||
                s is ProfileError,
          )
          .timeout(const Duration(seconds: 12));
      bloc.add(LoadProfileData());
      await done;
    } catch (_) {
      // Keep cached profile if refresh fails; loader still dismisses cleanly.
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

  List<EventModel> _filterEvents(List<EventModel> source) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return source;
    return source.where((e) {
      return e.name.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q) ||
          e.eventType.toLowerCase().contains(q) ||
          e.about.toLowerCase().contains(q);
    }).toList();
  }

  void _openEdit() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<ProfileBloc>(),
          child: const CreateAccScreen(mode: CreateAccMode.UPDATE),
        ),
      ),
    );
  }

  void _showProfileQr() {
    HapticFeedback.lightImpact();
    showProfileQrDialog(
      context,
      widget.profile.id.toString(),
      widget.profile.name,
    );
  }

  Widget _buildBannerAvatar(ColorScheme scheme) {
    final initials = widget.profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();
    final hasNetImage = widget.profile.picture.startsWith('http');

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF1E1B2B) : Colors.white,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : scheme.primary.withValues(alpha: 0.14),
          width: 0.9,
        ),
        boxShadow: DevicePerfService.instance.allowShadows
            ? const [
                BoxShadow(
                  color: Color(0x1F1F1228),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: hasNetImage
            ? CachedImage(
                imageUrl: widget.profile.picture,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                errorWidget: _initialsFallback(scheme, initials),
              )
            : _initialsFallback(scheme, initials),
      ),
    );
  }

  Widget _initialsFallback(ColorScheme scheme, String initials) {
    return Container(
      color: scheme.primary.withValues(alpha: 0.12),
      child: Center(
        child: Text(
          initials.isEmpty ? 'E' : initials,
          style: ExcelTypography.flex(
            fontSize: 25,
            wght: 920,
            wdth: 112,
            rond: 100,
            color: scheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _statColumn(String value, String label, ColorScheme scheme) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ExcelTypography.flex(
              fontSize: 19,
              wght: 900,
              wdth: 108,
              rond: 90,
              color: scheme.onSurface,
              tabularNums: true,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: ExcelTypography.labelSm(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
            ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _profileDetailRow(
    List<List<dynamic>> icon,
    String label,
    String value,
    ColorScheme scheme, {
    int maxLines = 1,
    bool showDivider = true,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                child: Center(
                  child: HugeIcon(
                    icon: icon,
                    size: 21,
                    color: scheme.primary,
                    strokeWidth: 2.1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: ExcelTypography.labelSm(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.72),
                      ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                      style: ExcelTypography.flex(
                        fontSize: 15,
                        wght: 780,
                        wdth: 103,
                        rond: 75,
                        color: scheme.onSurface,
                      ).copyWith(height: 1.28),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 0.7,
            indent: 46,
            endIndent: 6,
            color: (Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black)
                .withValues(alpha: 0.08),
          ),
      ],
    );
  }

  Widget _emptyState({
    required List<List<dynamic>> icon,
    required String title,
    required String subtitle,
  }) {
    final scheme = context.excelColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(
            icon: icon,
            size: 46,
            color: scheme.primary,
            strokeWidth: 2.0,
          ),
          const SizedBox(height: 16),
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: ExcelTypography.flex(
              fontSize: 28,
              wght: 940,
              wdth: 118,
              rond: 100,
              slnt: -8,
              letterSpacing: -1.0,
              height: 0.98,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: ExcelTypography.bodyMd(
              color: scheme.onSurfaceVariant,
            ).copyWith(fontSize: 14.5, height: 1.42),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final hideProfileCard = _isSearchFocused || _searchQuery.isNotEmpty;

    return BlocSelector<IndexCubit, IndexState, int>(
      selector: (s) => s.navBarIndex,
      builder: (context, navBarIndex) => PopScope(
        canPop: !(navBarIndex == 3 && hideProfileCard),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && navBarIndex == 3 && hideProfileCard) {
            context.read<IndexCubit>().markBackHandledByChild();
            _searchController.clear();
            _searchFocusNode.unfocus();
            setState(() {
              _searchQuery = '';
              _isSearchFocused = false;
            });
          }
        },
        child: BlocListener<IndexCubit, IndexState>(
      listenWhen: (prev, curr) =>
          curr.exploreSearchFocusTick != prev.exploreSearchFocusTick,
      listener: (context, state) {
        if (state.navBarIndex == 3 &&
            state.exploreSearchFocusTick != _lastFocusTick) {
          _lastFocusTick = state.exploreSearchFocusTick;
          _focusSearch();
        }
      },
      child: Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerUp: (_) {
            if (_pullRefreshArmed) {
              _pullRefreshArmed = false;
              _pullSearchArmed = false;
              _pullSearchProgress.value = 0.0;
              _runPullRefresh();
            } else if (_pullSearchArmed) {
              _pullSearchArmed = false;
              _pullSearchProgress.value = 0.0;
              if (_isSearchFocused || _searchQuery.isNotEmpty) {
                _searchController.clear();
                _searchFocusNode.unfocus();
                setState(() {
                  _searchQuery = '';
                  _isSearchFocused = false;
                });
              } else {
                _focusSearch();
              }
            } else if (_pullSearchProgress.value != 0.0) {
              _pullSearchProgress.value = 0.0;
            }
          },
          child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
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
              final delta = notification.scrollDelta ?? 0;
              if (_searchFocusNode.hasFocus &&
                  notification.dragDetails != null &&
                  delta > 2 &&
                  notification.metrics.pixels > 0) {
                _searchFocusNode.unfocus();
              }
              if (_isExpanded &&
                  delta > 4 &&
                  notification.metrics.pixels > 16) {
                setState(() => _isExpanded = false);
              }
            }
            return false;
          },
          child: CustomScrollView(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                alignment: Alignment.topCenter,
                child: hideProfileCard
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: EdgeInsets.fromLTRB(
                          ExcelSpacing.pageMargin,
                          topPad + 12,
                          ExcelSpacing.pageMargin,
                          14,
                        ),
                        child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: Theme.of(context).brightness == Brightness.dark
                          ? [
                              Color.lerp(
                                const Color(0xFF282336),
                                scheme.primary,
                                0.18,
                              )!
                                  .withValues(alpha: 0.78),
                              const Color(0xFF1A1725).withValues(alpha: 0.86),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.94),
                              Color.lerp(
                                Colors.white,
                                scheme.primary,
                                0.06,
                              )!
                                  .withValues(alpha: 0.86),
                            ],
                    ),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.14)
                          : scheme.primary.withValues(alpha: 0.14),
                      width: 0.9,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Soft banner + top-right QR & Sign Out + overlapping avatar
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 122,
                            width: double.infinity,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              // Concentric with outer 28 radius - 12 padding = 16
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? 0.10
                                      : 0.24,
                                ),
                                width: 0.8,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? 'assets/images/multiverse_bg_dark.jpg'
                                      : 'assets/images/multiverse_bg_light.jpg',
                                  fit: BoxFit.cover,
                                  cacheWidth: 640,
                                  filterQuality: FilterQuality.low,
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        scheme.primary.withValues(
                                          alpha: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? 0.42
                                              : 0.30,
                                        ),
                                        ExcelColors.brandCoral.withValues(
                                          alpha: 0.18,
                                        ),
                                        const Color(0xFF14121A).withValues(
                                          alpha: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? 0.40
                                              : 0.08,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Subtle centered Excel 2026 emblem watermark
                                Positioned(
                                  right: -18,
                                  bottom: -24,
                                  child: Image.asset(
                                    ExcelAssets.logoWhite,
                                    width: 112,
                                    height: 112,
                                    fit: BoxFit.contain,
                                    cacheWidth: 220,
                                    color: Colors.white.withValues(alpha: 0.22),
                                    colorBlendMode: BlendMode.modulate,
                                    filterQuality: FilterQuality.low,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.topLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: _FrostedCircleIcon(
                                      icon: HugeIcons
                                          .strokeRoundedNotification02,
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
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _FrostedCircleIcon(
                                          icon: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? HugeIcons.strokeRoundedSun03
                                              : HugeIcons.strokeRoundedMoon02,
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            context.read<ThemeCubit>().toggle();
                                          },
                                        ),
                                        const SizedBox(width: 8),
                                        _FrostedCircleIcon(
                                          icon: HugeIcons.strokeRoundedQrCode,
                                          onTap: _showProfileQr,
                                        ),
                                        const SizedBox(width: 8),
                                        _FrostedCircleIcon(
                                          icon: HugeIcons.strokeRoundedLogout03,
                                          onTap: widget.onLogout,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 12,
                            bottom: -36,
                            child: _buildBannerAvatar(scheme),
                          ),
                        ],
                      ),
                      const SizedBox(height: 44),

                      // Name + 2-line institution (single Edit button lives inside expanded drawer!)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.profile.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ExcelTypography.flex(
                                fontSize: 44,
                                wght: 980,
                                wdth: 122,
                                rond: 100,
                                slnt: -10,
                                letterSpacing: -1.8,
                                height: 0.94,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.profile.institutionName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ExcelTypography.bodySm(
                                color: scheme.onSurfaceVariant,
                              ).copyWith(fontSize: 13.5, height: 1.32),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 3-column divider stats row matching card glass aesthetic
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white.withValues(alpha: 0.06)
                              : scheme.primary.withValues(alpha: 0.055),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                (Theme.of(context).brightness == Brightness.dark
                                        ? Colors.white
                                        : scheme.primary)
                                    .withValues(alpha: 0.10),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            _statColumn(
                              '${widget.profile.registeredEvents.length}',
                              'registered',
                              scheme,
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black)
                                  .withValues(alpha: 0.10),
                            ),
                            BlocSelector<FavoritesBloc, FavoritesState, int>(
                              selector: (s) => s.favoriteIds.length,
                              builder: (_, likedCount) => _statColumn(
                                '$likedCount',
                                'liked',
                                scheme,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black)
                                  .withValues(alpha: 0.10),
                            ),
                            _statColumn(
                              '#${widget.profile.id}',
                              'excel id',
                              scheme,
                            ),
                          ],
                        ),
                      ),

                      // Expandable inline profile details right inside the card!
                      AnimatedSize(
                        duration: const Duration(milliseconds: 280),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        alignment: Alignment.topCenter,
                        child: _isExpanded
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  4,
                                  10,
                                  4,
                                  2,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _profileDetailRow(
                                      HugeIcons.strokeRoundedUser02,
                                      'Gender',
                                      widget.profile.gender,
                                      scheme,
                                    ),
                                    _profileDetailRow(
                                      HugeIcons.strokeRoundedCall,
                                      'Phone',
                                      widget.profile.mobileNumber,
                                      scheme,
                                    ),
                                    _profileDetailRow(
                                      HugeIcons.strokeRoundedMail01,
                                      'Email',
                                      widget.profile.email,
                                      scheme,
                                    ),
                                    _profileDetailRow(
                                      HugeIcons.strokeRoundedMortarboard02,
                                      'Institution',
                                      widget.profile.institutionName,
                                      scheme,
                                      maxLines: 2,
                                      showDivider: false,
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: _openEdit,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: scheme.primary,
                                        side: BorderSide(
                                          color: scheme.primary
                                              .withValues(alpha: 0.32),
                                        ),
                                        shape: const StadiumBorder(),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                        ),
                                      ),
                                      icon: HugeIcon(
                                        icon: HugeIcons.strokeRoundedEdit02,
                                        size: 16,
                                        color: scheme.primary,
                                        strokeWidth: 2,
                                      ),
                                      label: Text(
                                        'Edit Profile',
                                        style: ExcelTypography.labelSm(
                                          color: scheme.primary,
                                        ).copyWith(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 12),

                      // Full-width pill CTA INSIDE the card (expands/collapses details!)
                      Material(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? scheme.primary
                            : scheme.onSurface,
                        borderRadius: ExcelRadius.pill,
                        child: InkWell(
                          borderRadius: ExcelRadius.pill,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _isExpanded = !_isExpanded);
                          },
                          child: SizedBox(
                            height: 50,
                            width: double.infinity,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isExpanded ? 'Hide Profile' : 'View Profile',
                                  style: ExcelTypography.flex(
                                    fontSize: 15.5,
                                    wght: 800,
                                    wdth: 106,
                                    rond: 90,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                AnimatedRotation(
                                  duration: const Duration(milliseconds: 240),
                                  turns: _isExpanded ? 0.5 : 0.0,
                                  child: const HugeIcon(
                                    icon: HugeIcons.strokeRoundedArrowDown01,
                                    color: Colors.white,
                                    size: 20,
                                    strokeWidth: 2.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Always-visible Low-Power Mode toggle outside View Profile
                      ValueListenableBuilder<PerfTier>(
                        valueListenable:
                            DevicePerfService.instance.tierNotifier,
                        builder: (context, tier, _) {
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          final isLite = tier == PerfTier.lite;
                          return Container(
                            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : scheme.primary.withValues(alpha: 0.045),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: (isDark ? Colors.white : scheme.primary)
                                    .withValues(alpha: 0.09),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Low-Power Mode',
                                        style: ExcelTypography.labelSm(
                                          color: scheme.onSurface,
                                        ).copyWith(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        'Reduces blur & shadows for smoother scrolling',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ExcelTypography.bodySm(
                                          color: scheme.onSurfaceVariant,
                                        ).copyWith(fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Switch(
                                  value: isLite,
                                  onChanged: (v) {
                                    HapticFeedback.lightImpact();
                                    DevicePerfService.instance.setManualTier(
                                      v ? PerfTier.lite : PerfTier.high,
                                    );
                                  },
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

            // Search bar below the profile card (also focused on 2nd tap of You tab)
            SliverToBoxAdapter(
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 240),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                padding: EdgeInsets.fromLTRB(
                  ExcelSpacing.pageMargin,
                  hideProfileCard ? topPad + 12 : 0,
                  ExcelSpacing.pageMargin,
                  12,
                ),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF26242E).withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.92),
                    borderRadius: ExcelRadius.pill,
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.14)
                          : scheme.primary.withValues(alpha: 0.14),
                      width: 0.9,
                    ),
                    boxShadow: DevicePerfService.instance.allowShadows
                        ? [
                            BoxShadow(
                              color: const Color(0xFF1F1228)
                                  .withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                              spreadRadius: -4,
                            ),
                          ]
                        : null,
                  ),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    textInputAction: TextInputAction.search,
                    style: ExcelTypography.bodyMd(
                      color: scheme.onSurface,
                    ).copyWith(fontSize: 14.5),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      hintText: _tabIndex == 0
                          ? 'Search registered events…'
                          : 'Search liked events…',
                      hintStyle: ExcelTypography.bodyMd(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                      ).copyWith(fontSize: 14),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 14, right: 8),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedSearch01,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                          strokeWidth: 2.0,
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 0,
                        minHeight: 0,
                      ),
                      suffixIcon: hideProfileCard
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _searchFocusNode.unfocus();
                                setState(() {
                                  _searchQuery = '';
                                  _isSearchFocused = false;
                                });
                              },
                              icon: HugeIcon(
                                icon: HugeIcons.strokeRoundedCancel01,
                                size: 17,
                                color: scheme.onSurfaceVariant,
                                strokeWidth: 2.0,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),

            BlocBuilder<FavoritesBloc, FavoritesState>(
              builder: (context, favState) => BlocBuilder<DiscoverBloc,
                  DiscoverState>(
                builder: (context, discoverState) {
                  final pool = discoverState is DiscoverLoaded
                      ? discoverState.events
                      : widget.profile.registeredEvents;
                  final likedEvents = pool
                      .where((e) => favState.favoriteIds.contains(e.id))
                      .toList();
                  final baseList = _tabIndex == 0
                      ? widget.profile.registeredEvents
                      : likedEvents;
                  final activeList = _filterEvents(baseList);
                  return _buildEventsSliver(context, activeList, bottomPad);

                },
              ),
            ),
          ],
        ),
        ),
        ),
        PullToSearchIndicator(
          progress: _pullSearchProgress,
          topOffset: hideProfileCard ? topPad + 64 : topPad + 16,
          isSearchActive: hideProfileCard,
          isRefreshing: _isPullRefreshing,
        ),

        _ProfileFloatingSwitcher(
          bottomPad: bottomPad,
          isSearchFocused: _isSearchFocused,
          tabIndex: _tabIndex,
          onTabSelected: (i) => setState(() => _tabIndex = i),
        ),
      ],
    ),
    ),
    ),
    );
  }


  Widget _buildEventsSliver(
    BuildContext context,
    List<EventModel> activeList,
    double bottomPad,
  ) {
    if (activeList.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPad + 150),
          child: Center(
            child: _searchQuery.trim().isNotEmpty
                ? _emptyState(
                    icon: HugeIcons.strokeRoundedSearch01,
                    title: 'No Matching\nEvents',
                    subtitle: 'Try a different keyword or clear your search.',
                  )
                : (_tabIndex == 0
                    ? _emptyState(
                        icon: HugeIcons.strokeRoundedTicket02,
                        title: 'No Registered\nEvents',
                        subtitle:
                            'Register for events from Explore or Schedule to see them right here.',
                      )
                    : _emptyState(
                        icon: HugeIcons.strokeRoundedFavourite,
                        title: 'No Liked\nEvents',
                        subtitle:
                            'Swipe left on any event card in Explore or Schedule to save it here.',
                      )),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        ExcelSpacing.pageMargin,
        4,
        ExcelSpacing.pageMargin,
        bottomPad + 166,
      ),
      sliver: SliverList.builder(
        itemCount: activeList.length,
        itemBuilder: (_, i) => DiscoverCard(event: activeList[i]),
      ),
    );
  }
}

/// Isolated keyboard-inset + nav-bar sync for the You tab: only this small
/// widget rebuilds on every IME slide frame, never BasicProfileDetails.
class _ProfileFloatingSwitcher extends StatelessWidget {
  final double bottomPad;
  final bool isSearchFocused;
  final int tabIndex;
  final ValueChanged<int> onTabSelected;

  const _ProfileFloatingSwitcher({
    required this.bottomPad,
    required this.isSearchFocused,
    required this.tabIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = keyboardBottom > 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final cubit = context.read<IndexCubit>();
      if (cubit.state.navBarIndex == 3 &&
          cubit.state.isNavBarVisible == isKeyboardOpen &&
          (isSearchFocused || !isKeyboardOpen)) {
        cubit.setNavBarVisible(!isKeyboardOpen);
      }
    });

    void selectByX(double dx, double width) {
      final idx = dx < width / 2 ? 0 : 1;
      if (idx != tabIndex) {
        HapticFeedback.selectionClick();
        onTabSelected(idx);
      }
    }

    return BlocSelector<IndexCubit, IndexState, bool>(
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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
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
                color: (Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF2A2931)
                        : const Color(0xFFDDD4E2))
                    .withValues(alpha: 0.92),
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.12
                        : 0.92,
                  ),
                  width: 1.0,
                ),
                boxShadow: DevicePerfService.instance.allowShadows
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                          spreadRadius: -4,
                        ),
                      ]
                    : null,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final half = constraints.maxWidth / 2;
                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: (d) => selectByX(d.localPosition.dx, half * 2),
                    onHorizontalDragUpdate: (d) => selectByX(d.localPosition.dx, half * 2),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 260),
                          curve: ExcelMotion.easeOut,
                          left: tabIndex * half,
                          top: 0,
                          bottom: 0,
                          width: half,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: ExcelRadius.pill,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            _switchSegment(
                              context: context,
                              label: 'Registered',
                              index: 0,
                              icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                              tabIndex: tabIndex,
                              onTap: onTabSelected,
                            ),
                            _switchSegment(
                              context: context,
                              label: 'Liked',
                              index: 1,
                              icon: HugeIcons.strokeRoundedFavourite,
                              tabIndex: tabIndex,
                              onTap: onTabSelected,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _switchSegment({
    required BuildContext context,
    required String label,
    required int index,
    required List<List<dynamic>> icon,
    required int tabIndex,
    required ValueChanged<int> onTap,
  }) {
    final active = tabIndex == index;
    final fg = active ? Colors.white : context.excelColors.onSurface;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap(index);
        },
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HugeIcon(icon: icon, color: fg, size: 15, strokeWidth: 2),
              const SizedBox(width: 5),
              Text(
                label,
                style: ExcelTypography.labelSm(color: fg).copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

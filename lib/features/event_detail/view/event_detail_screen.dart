import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/discover/widgets/discover_card.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_bloc.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_event.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_state.dart';
import 'package:excelapp2025/features/event_detail/data/models/event_detail_model.dart';
import 'package:excelapp2025/features/event_detail/data/models/team_result_models.dart';
import 'package:excelapp2025/features/event_detail/data/repository/event_detail_repo.dart';
import 'package:excelapp2025/features/event_detail/data/repository/team_result_repo.dart';
import 'package:excelapp2025/features/event_detail/widgets/event_qr_sheet.dart';
import 'package:excelapp2025/features/event_detail/widgets/event_results_card.dart';
import 'package:excelapp2025/features/event_detail/widgets/team_registration_sheet.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/view/create_acc_screen.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class EventDetailScreen extends StatelessWidget {
  final int eventId;
  final EventModel? previewEvent;
  final Animation<double>? routeAnimation;
  final Rect? originRect;

  const EventDetailScreen({
    super.key,
    required this.eventId,
    this.previewEvent,
    this.routeAnimation,
    this.originRect,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          EventDetailBloc(eventDetailRepo: EventDetailRepo())
            ..add(LoadEventDetailEvent(eventId)),
      child: EventDetailScreenView(
        previewEvent: previewEvent,
        routeAnimation: routeAnimation,
        originRect: originRect,
      ),
    );
  }
}

class EventDetailScreenView extends StatefulWidget {
  final EventModel? previewEvent;
  final Animation<double>? routeAnimation;
  final Rect? originRect;

  const EventDetailScreenView({
    super.key,
    this.previewEvent,
    this.routeAnimation,
    this.originRect,
  });

  @override
  State<EventDetailScreenView> createState() => _EventDetailScreenViewState();
}

class _EventDetailScreenViewState extends State<EventDetailScreenView> {
  int _selectedTabIndex = 0;

  static const _tabs = [
    (label: 'About', icon: HugeIcons.strokeRoundedInformationCircle),
    (label: 'Format', icon: HugeIcons.strokeRoundedLayers01),
    (label: 'Rules', icon: HugeIcons.strokeRoundedLegalHammer),
    (label: 'Contact', icon: HugeIcons.strokeRoundedCall),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return PredictiveBackWrapper(
      onBack: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
      body: BlocListener<EventDetailBloc, EventDetailState>(
        listener: (context, state) {
          if (state is RegistrationSuccess) {
            _launchRegistrationLink(context, state.registrationLink);
          } else if (state is RegistrationRequiresLogin) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please login to continue'),
                backgroundColor: Colors.orange,
              ),
            );
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          } else if (state is RegistrationRequiresProfile) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please complete your profile to register'),
                backgroundColor: Colors.orange,
              ),
            );
            final bloc = ProfileBloc();
            bloc.add(LoadProfileData());
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreateAccScreen(mode: CreateAccMode.UPDATE),
              ),
            );
          } else if (state is RegistrationFailed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        child: BlocBuilder<EventDetailBloc, EventDetailState>(
          builder: (context, state) {
            final loadedEvent = _getEventFromState(state);
            final preview = widget.previewEvent;

            // Show instant frosted hero sheet using previewEvent if API is loading/unavailable
            if (loadedEvent == null && preview == null) {
              if (state is EventDetailLoading) {
                return Center(
                  child: ExcelMonochromeLoader(
                    size: 68,
                    color: scheme.primary,
                  ),
                );
              }
              return Center(
                child: Text(
                  'Failed to load event details',
                  style: ExcelTypography.bodyMd(color: Colors.white70),
                ),
              );
            }

            final id = loadedEvent?.id ?? preview!.id;
            final name = loadedEvent?.name ?? preview!.name;
            final icon = loadedEvent?.icon ?? preview!.icon;
            final category = loadedEvent?.category ?? preview!.category;
            final eventType = loadedEvent?.eventType ?? preview!.eventType;
            final venue = loadedEvent?.venue ?? preview!.venue;
            final datetime = loadedEvent?.datetime ?? preview!.datetime;
            final prizeMoney = loadedEvent?.prizeMoney ?? preview!.prizeMoney;
            final isTeam = loadedEvent?.isTeam ?? preview!.isTeam;
            final teamSize = loadedEvent?.teamSize;
            final teamLabel = !isTeam
                ? 'Solo'
                : (teamSize != null && teamSize > 0)
                    ? 'Team of $teamSize'
                    : 'Team';
            final about = (loadedEvent?.about.isNotEmpty == true)
                ? loadedEvent!.about
                : (preview?.about ?? '');
            final formatText = loadedEvent?.format ?? '';
            final rulesText = loadedEvent?.rules ?? '';
            final entryFee = loadedEvent?.entryFee ?? 0;
            final regLink = loadedEvent?.registrationLink ?? '';
            final isRegistered = loadedEvent?.registration != null;
            final isLoading = state is RegistrationLoading;

            final accent = preview != null
                ? eventAccentColor(preview)
                : scheme.primary;

            return _EventDetailSheetLayout(
              eventId: id,
              name: name,
              icon: icon,
              subtitle: '${formatEventCategory(category)}  •  Excel 2026',
              typeLabel: eventType.isNotEmpty
                  ? eventType[0].toUpperCase() + eventType.substring(1)
                  : 'Event',
              dateLabel: DateFormat('MMM dd').format(datetime.toLocal()),
              timeLabel: DateFormat('h:mm a').format(datetime.toLocal()),
              venueLabel: venue.split(',').first.trim(),
              feeLabel: entryFee > 0 ? '₹$entryFee' : '₹0',
              prizeLabel: (prizeMoney != null && prizeMoney > 0)
                  ? '₹${NumberFormat('#,##,###').format(prizeMoney)}'
                  : 'Free',
              isTeam: isTeam,
              teamLabel: teamLabel,
              about: about,
              formatText: formatText,
              rulesText: rulesText,
              eventHead1: loadedEvent?.eventHead1,
              eventHead2: loadedEvent?.eventHead2,
              accent: accent,
              routeAnimation: widget.routeAnimation,
              originRect: widget.originRect,
              selectedTabIndex: _selectedTabIndex,
              onTabSelected: (i) => setState(() => _selectedTabIndex = i),
              isRegistered: isRegistered,
              registrationData: loadedEvent?.registration,
              isLoading: isLoading,
              onRegister: () {
                // Any event with an explicit registration link opens that link,
                // including team events (native team sheet is the fallback).
                if (loadedEvent != null && regLink.isNotEmpty) {
                  _launchRegistrationLink(context, regLink);
                } else if (isTeam) {
                  showTeamRegistrationSheet(
                    context,
                    eventId: id,
                    eventName: name,
                    accent: accent,
                    isAlreadyRegistered: isRegistered,
                  );
                } else if (loadedEvent != null) {
                  context.read<EventDetailBloc>().add(
                    RegisterForEventEvent(
                      eventId: id,
                      registrationLink: regLink,
                    ),
                  );
                } else {
                  launchUrl(Uri.parse('https://excelmec.org'));
                }
              },
            );
          },
        ),
      ),
      ),
    );
  }

  EventDetailModel? _getEventFromState(EventDetailState state) {
    if (state is EventDetailLoaded) return state.event;
    if (state is RegistrationLoading) return state.event;
    if (state is RegistrationSuccess) return state.event;
    if (state is RegistrationRequiresLogin) return state.event;
    if (state is RegistrationRequiresProfile) return state.event;
    if (state is RegistrationFailed) return state.event;
    return null;
  }

  Future<void> _launchRegistrationLink(BuildContext context, String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      final normalized = trimmed.startsWith('/')
          ? 'https://excelmec.org$trimmed'
          : 'https://$trimmed';
      uri = Uri.tryParse(normalized);
    }
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open registration link')),
        );
      }
    }
  }
}

class _EventDetailSheetLayout extends StatefulWidget {
  final int eventId;
  final String name;
  final String icon;
  final String subtitle;
  final String typeLabel;
  final String dateLabel;
  final String timeLabel;
  final String venueLabel;
  final String feeLabel;
  final String prizeLabel;
  final bool isTeam;
  final String teamLabel;
  final String about;
  final String formatText;
  final String rulesText;
  final dynamic eventHead1;
  final dynamic eventHead2;
  final Color accent;
  final Animation<double>? routeAnimation;
  final Rect? originRect;
  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;
  final bool isRegistered;
  final dynamic registrationData;
  final bool isLoading;
  final VoidCallback onRegister;

  const _EventDetailSheetLayout({
    required this.eventId,
    required this.name,
    required this.icon,
    required this.subtitle,
    required this.typeLabel,
    required this.dateLabel,
    required this.timeLabel,
    required this.venueLabel,
    required this.feeLabel,
    required this.prizeLabel,
    required this.isTeam,
    required this.teamLabel,
    required this.about,
    required this.formatText,
    required this.rulesText,
    required this.eventHead1,
    required this.eventHead2,
    required this.accent,
    this.routeAnimation,
    this.originRect,
    required this.selectedTabIndex,
    required this.onTabSelected,
    required this.isRegistered,
    this.registrationData,
    required this.isLoading,
    required this.onRegister,
  });

  @override
  State<_EventDetailSheetLayout> createState() =>
      _EventDetailSheetLayoutState();
}

class _EventDetailSheetLayoutState extends State<_EventDetailSheetLayout>
    with SingleTickerProviderStateMixin {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  late final AnimationController _registerSweepController;
  double _sheetExtent = 0.58;
  bool _isDismissing = false;
  double _tabDragDx = 0.0;
  int _tabSlideDir = 1; // +1 = next tab (from right), -1 = prev tab (from left)
  bool _isPointerDown = false;
  bool _isSweepingRegister = false;
  EventResultsResponse? _results;
  bool _liveRegistered = false;
  bool _isCheckingReg = true;
  bool _isLoadingTeam = false;
  bool _justCopied = false;
  bool _teamExpanded = false;
  Map<String, dynamic>? _teamDetails;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onExtentChanged);
    _registerSweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    // Hydrate synchronously in 0ms from SWR memory cache so repeat opens
    // show Registered + Team Code instantly with zero spinner or refetch!
    final cachedStatus =
        TeamResultRepo.getCachedRegistrationStatus(widget.eventId);
    final cachedTeamId = (cachedStatus?['teamId'] as int?) ??
        _extractTeamId(widget.registrationData);
    final cachedTeam = cachedTeamId != null
        ? TeamResultRepo.getCachedTeamDetails(cachedTeamId)
        : null;
    if (cachedStatus != null) {
      _liveRegistered = cachedStatus['registered'] == true || widget.isRegistered;
      _teamDetails = cachedTeam;
      _isCheckingReg = false;
      _isLoadingTeam = false;
    } else {
      _liveRegistered = widget.isRegistered;
    }
    _loadResults();
    if (cachedStatus == null ||
        (_liveRegistered && widget.isTeam && _teamDetails == null)) {
      _loadRegistrationAndTeam();
    }
  }

  @override
  void didUpdateWidget(covariant _EventDetailSheetLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.registrationData != oldWidget.registrationData &&
        widget.registrationData != null) {
      _loadRegistrationAndTeam();
    }
  }

  int? _extractTeamId(dynamic reg) {
    if (reg is Map) {
      final tid = reg['teamId'] ?? reg['TeamId'];
      if (tid is num && tid > 0) return tid.toInt();
      if (tid is String) {
        final parsed = int.tryParse(tid);
        if (parsed != null && parsed > 0) return parsed;
      }
      final teamObj = reg['team'];
      if (teamObj is Map) {
        final nestedId = teamObj['id'];
        if (nestedId is num && nestedId > 0) return nestedId.toInt();
      }
    }
    return null;
  }

  Future<void> _loadRegistrationAndTeam() async {
    try {
      final isTeamEvent = widget.isTeam;
      final status = await TeamResultRepo.fetchRegistrationStatus(widget.eventId);
      final isReg = status['registered'] == true || widget.isRegistered;
      int? teamId = (status['teamId'] as int?) ??
          _extractTeamId(widget.registrationData);

      // Mirror Excel2025-Main: fall back to locally saved teamId when
      // `GET /api/registration/{eventId}` returns only boolean `true`.
      if (isReg && teamId == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final stored = prefs.getInt('event_${widget.eventId}_teamId');
          if (stored != null && stored > 0) teamId = stored;
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _liveRegistered = isReg;
          _isCheckingReg = false;
          _isLoadingTeam = isReg && isTeamEvent && teamId != null && _teamDetails == null;
        });
      }

      Map<String, dynamic>? team = _teamDetails;
      if (isReg && teamId != null && teamId > 0) {
        team = await TeamResultRepo.fetchTeamDetails(teamId);
      }
      if (mounted) {
        setState(() {
          _teamDetails = team;
          _isLoadingTeam = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isCheckingReg = false;
          _isLoadingTeam = false;
        });
      }
    }
  }

  Future<void> _loadResults() async {
    try {
      final res = await TeamResultRepo.fetchEventResults(widget.eventId);
      if (mounted && res.results.isNotEmpty) {
        setState(() => _results = res);
      }
    } catch (_) {
      // Results may not be published yet.
    }
  }

  void _onExtentChanged() {
    if (!mounted || _isDismissing) return;
    final extent = _sheetController.size;
    if ((extent - _sheetExtent).abs() > 0.001) {
      setState(() => _sheetExtent = extent);
    }
    // Only dismiss AFTER the user releases their finger — never mid-drag!
    if (!_isPointerDown && extent <= 0.30) {
      _dismiss(fromDrag: true);
    }
  }

  void _dismiss({bool fromDrag = true}) {
    if (_isDismissing || !mounted) return;
    setState(() => _isDismissing = true);
    Navigator.of(context).pop();
  }

  Future<void> _copyTeamCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _justCopied = true);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _justCopied = false);
    });
  }

  Widget _buildExpandedTeamDrawer() {
    final team = _teamDetails;
    if (team == null) return const SizedBox.shrink();
    final teamName = (team['name'] ?? 'Your Team').toString();
    final teamCode = (team['id'] ?? '').toString();
    final members = (team['members'] is List)
        ? (team['members'] as List)
        : const <dynamic>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _justCopied
              ? Colors.white.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.24),
          width: _justCopied ? 1.3 : 0.9,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded, color: Colors.white, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  teamName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ExcelTypography.flex(
                    fontSize: 22,
                    wght: 940,
                    wdth: 116,
                    rond: 100,
                    slnt: -7,
                    letterSpacing: -0.7,
                    height: 1.0,
                    color: Colors.white,
                  ),
                ),
              ),
              if (teamCode.isNotEmpty)
                GestureDetector(
                  onTap: () => _copyTeamCode(teamCode),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _justCopied
                          ? const Color(0xFF16A34A)
                          : Colors.white,
                      borderRadius: ExcelRadius.pill,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Row(
                        key: ValueKey('drawer-pill-$_justCopied'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _justCopied ? 'COPIED' : teamCode,
                            style: ExcelTypography.labelSm(
                              color: _justCopied
                                  ? Colors.white
                                  : widget.accent,
                            ).copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _justCopied
                                ? Icons.check_rounded
                                : Icons.copy_rounded,
                            size: 13,
                            color: _justCopied ? Colors.white : widget.accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (members.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...members.map((m) {
              final name = m is Map ? (m['name'] ?? 'Member').toString() : '$m';
              final initials = name
                  .trim()
                  .split(RegExp(r'\s+'))
                  .where((s) => s.isNotEmpty)
                  .take(2)
                  .map((s) => s[0].toUpperCase())
                  .join();
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.40),
                          width: 1.0,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          initials.isEmpty ? 'M' : initials,
                          style: ExcelTypography.flex(
                            fontSize: 13,
                            wght: 950,
                            wdth: 118,
                            rond: 100,
                            slnt: -8,
                            letterSpacing: -0.4,
                            height: 1.0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ExcelTypography.bodySm(color: Colors.white)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Future<void> _onRegisterTap() async {
    if (_isCheckingReg || widget.isLoading || _isSweepingRegister) return;
    if (_liveRegistered || widget.isRegistered) {
      if (widget.isTeam && (_teamDetails != null || _isLoadingTeam)) {
        HapticFeedback.selectionClick();
        setState(() => _teamExpanded = !_teamExpanded);
      }
      return;
    }
    setState(() => _isSweepingRegister = true);
    try {
      await _registerSweepController.forward(from: 0.0);
    } finally {
      if (mounted) {
        _registerSweepController.reset();
        setState(() => _isSweepingRegister = false);
      }
    }
    if (mounted) {
      widget.onRegister();
      // Refresh live registration & team details once the user finishes registering.
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _loadRegistrationAndTeam();
      });
    }
  }

  void _onHandleDragUpdate(DragUpdateDetails details, double screenH) {
    if (!_sheetController.isAttached) return;
    final next = (_sheetController.size - details.delta.dy / screenH)
        .clamp(0.0, 1.0);
    _sheetController.jumpTo(next);
  }

  void _onHandleDragEnd(DragEndDetails details) {
    if (!_sheetController.isAttached) return;
    final size = _sheetController.size;
    final vel = details.primaryVelocity ?? 0;
    if (vel > 650 || size < 0.36) {
      _dismiss(fromDrag: true);
    } else if (vel < -450 || size > 0.74) {
      _sheetController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 360),
        curve: const Cubic(0.05, 0.7, 0.1, 1.0),
      );
    } else {
      _sheetController.animateTo(
        0.58,
        duration: const Duration(milliseconds: 360),
        curve: const Cubic(0.05, 0.7, 0.1, 1.0),
      );
    }
  }

  @override
  void dispose() {
    _registerSweepController.dispose();
    _sheetController.removeListener(_onExtentChanged);
    _sheetController.dispose();
    super.dispose();
  }

  Widget _buildMiniThumb(double size) {
    final child = widget.icon.startsWith('assets/')
        ? Image.asset(
            widget.icon,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: 120,
          )
        : widget.icon.isNotEmpty
            ? CachedImage(
                imageUrl: widget.icon,
                width: size,
                height: size,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.circular(10),
              )
            : Container(
                width: size,
                height: size,
                color: Colors.black,
                child: const Icon(
                  Icons.event_rounded,
                  color: Colors.white54,
                  size: 18,
                ),
              );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ColoredBox(
        color: Colors.black,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;

    // Sheet extent 0.58 (resting below hero) -> 1.0 (true fullscreen sheet)
    final expandT = ((_sheetExtent - 0.58) / (1.0 - 0.58)).clamp(0.0, 1.0);
    final heroFade = (1.0 - expandT * 1.4).clamp(0.0, 1.0);
    final compactHeaderT = ((expandT - 0.55) / 0.45).clamp(0.0, 1.0);
    // Smooth, continuous cross-fade for the 3-line metadata summary as the
    // hero pills disappear on the way to fullscreen.
    final metaReveal = const Cubic(0.22, 1.0, 0.36, 1.0)
        .transform(((expandT - 0.42) / 0.58).clamp(0.0, 1.0));
    final heroHeight = screenH * 0.46;
    // Animate sheet top corners (32 -> 0 fullscreen feel)
    final sheetRadius = lerpDouble(32.0, 0.0, expandT)!;

    // Choreographed entrance: bg image softly fades/settles in place while sheet rises up!
    final routeAnim = widget.routeAnimation;
    final bgAnim = routeAnim != null
        ? CurvedAnimation(
            parent: routeAnim,
            curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
          )
        : const AlwaysStoppedAnimation<double>(1.0);
    final sheetRiseAnim = routeAnim != null
        ? CurvedAnimation(
            parent: routeAnim,
            curve: const Cubic(0.05, 0.7, 0.1, 1.0),
          )
        : const AlwaysStoppedAnimation<double>(1.0);

    return Listener(
      onPointerDown: (_) => _isPointerDown = true,
      onPointerUp: (_) {
        _isPointerDown = false;
        if (_sheetController.isAttached && _sheetController.size < 0.36) {
          _dismiss(fromDrag: true);
        } else if (_sheetController.isAttached) {
          final s = _sheetController.size;
          if (s > 0.36 && s < 0.56) {
            _sheetController.animateTo(
              0.58,
              duration: const Duration(milliseconds: 280),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            );
          } else if (s >= 0.56 && s < 0.98 && s != 0.58) {
            _sheetController.animateTo(
              s > 0.76 ? 1.0 : 0.58,
              duration: const Duration(milliseconds: 280),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            );
          }
        }
      },
      onPointerCancel: (_) => _isPointerDown = false,
      child: AnimatedBuilder(
        animation: Listenable.merge([bgAnim, sheetRiseAnim]),
        builder: (context, _) {
          final riseT = sheetRiseAnim.value;
          // Pull-down fraction when user drags sheet below resting 0.58
          final pullDownT = ((0.58 - _sheetExtent) / 0.34).clamp(0.0, 1.0);
          final pullBlur = pullDownT * 18.0;
          final dynamicHeroHeight =
              (screenH * (1.0 - _sheetExtent) + 56).clamp(heroHeight + 48, screenH);

          const debugMultiverseArt = [
            'assets/images/event_art_magenta.jpg',
            'assets/images/event_art_teal.jpg',
            'assets/images/event_art_coral.jpg',
            'assets/images/event_art_violet.jpg',
            'assets/images/event_art_emerald.jpg',
          ];
          final displayIcon = kDebugMode
              ? debugMultiverseArt[widget.eventId.abs() % debugMultiverseArt.length]
              : widget.icon;

          final heroPhoto = Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              if (displayIcon.startsWith('assets/'))
                Image.asset(
                  displayIcon,
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                )
              else if (displayIcon.isNotEmpty)
                CachedImage(
                  imageUrl: displayIcon,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.zero,
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x660E0D14),
                      Colors.transparent,
                      Color(0xCC0E0D14),
                    ],
                    stops: [0.0, 0.40, 1.0],
                  ),
                ),
              ),
            ],
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              // Subtle scrim behind sheet when dragged down
              GestureDetector(
                onTap: _dismiss,
                child: ColoredBox(
                  color: Colors.black.withValues(
                    alpha: (0.68 * (_sheetExtent / 0.58) * riseT)
                        .clamp(0.0, 0.68),
                  ),
                ),
              ),

              // Symmetric hero photo: fades in smoothly with soft focus pull on open,
              // and blurs/fades out identically on dismiss or pull-down!
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: dynamicHeroHeight,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (riseT *
                            (1.0 - expandT * 0.45) *
                            (1.0 - pullDownT * 0.90))
                        .clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1.0 + expandT * 0.08 + pullDownT * 0.06,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: (pullBlur + (1.0 - riseT) * 18.0)
                              .clamp(0.0, 22.0),
                          sigmaY: (pullBlur + (1.0 - riseT) * 18.0)
                              .clamp(0.0, 22.0),
                        ),
                        child: heroPhoto,
                      ),
                    ),
                  ),
                ),
              ),

        // Top circular frosted Back button
        if (heroFade > 0.05)
          Positioned(
            left: ExcelSpacing.pageMargin,
            top: topPad + 10,
            child: Opacity(
              opacity: (heroFade * riseT * (1.0 - pullDownT)).clamp(0.0, 1.0),
              child: Material(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF26242E).withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.88),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _dismiss,
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: scheme.onSurface,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Top-right circular frosted QR share button (encodes excelmec.org event/team link)
        if (heroFade > 0.05)
          Positioned(
            right: ExcelSpacing.pageMargin,
            top: topPad + 10,
            child: Opacity(
              opacity: (heroFade * riseT * (1.0 - pullDownT)).clamp(0.0, 1.0),
              child: Material(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF26242E).withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.88),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => showEventQrDialog(
                    context,
                    eventId: widget.eventId,
                    eventName: widget.name,
                    accent: widget.accent,
                    teamCode: _teamDetails?['id']?.toString(),
                  ),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedQrCode,
                        color: scheme.onSurface,
                        size: 20,
                        strokeWidth: 2.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // 2x3 grid of accent-tinted frosted stat pills floating over the hero photo
        // (fades away smoothly as the sheet expands to fullscreen)
        if (heroFade > 0.05)
          Positioned(
            left: ExcelSpacing.pageMargin,
            right: ExcelSpacing.pageMargin,
            bottom: screenH * _sheetExtent + 16,
            child: IgnorePointer(
              child: Builder(
                builder: (context) {
                  final pillsOpacity =
                      (heroFade * riseT * (1.0 - pullDownT)).clamp(0.0, 1.0);
                  if (pillsOpacity <= 0.01) return const SizedBox.shrink();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.calendar_today_rounded,
                              label: 'Date',
                              value: widget.dateLabel,
                              accent: const Color(0xFFC81D5E),
                              opacity: pillsOpacity,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.schedule_rounded,
                              label: 'Time',
                              value: widget.timeLabel,
                              accent: const Color(0xFFD95B26),
                              opacity: pillsOpacity,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.location_on_outlined,
                              label: 'Venue',
                              value: widget.venueLabel,
                              accent: const Color(0xFF007A8C),
                              opacity: pillsOpacity,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.payments_outlined,
                              label: 'Entry Fee',
                              value: widget.feeLabel,
                              accent: const Color(0xFF6B46C1),
                              opacity: pillsOpacity,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.emoji_events_outlined,
                              label: 'Prize',
                              value: widget.prizeLabel,
                              accent: const Color(0xFFC2820A),
                              opacity: pillsOpacity,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HeroStatPill(
                              icon: Icons.groups_outlined,
                              label: 'Team',
                              value: widget.teamLabel,
                              accent: const Color(0xFFB83280),
                              opacity: pillsOpacity,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),

        // Real 2-stop DraggableScrollableSheet morphing directly from the tapped
        // card's exact bounds (`originRect`) when opening & collapsing back on dismiss!
        Builder(
          builder: (context) {
            final fullSheetTop = screenH * (1.0 - _sheetExtent);

            // Exact symmetric open/dismiss: sheet slides straight up on open
            // and straight down on dismiss at the exact same speed & curve!
            final slideDownY = (1.0 - riseT) * (screenH - fullSheetTop + 48);

            if (_isDismissing || riseT < 0.992) {
              return Positioned(
                left: 0,
                right: 0,
                top: fullSheetTop,
                height: screenH - fullSheetTop,
                child: Transform.translate(
                  offset: Offset(0, slideDownY),
                  child: ClipRRect(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(sheetRadius),
                      topRight: Radius.circular(sheetRadius),
                    ),
                    child: Container(
                      color: scheme.surface.withValues(alpha: 0.96),
                      padding: const EdgeInsets.fromLTRB(
                        ExcelSpacing.pageMargin,
                        14,
                        ExcelSpacing.pageMargin,
                        0,
                      ),
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Center(
                              child: Container(
                                width: 42,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  color: widget.accent.withValues(alpha: 0.34),
                                  borderRadius: ExcelRadius.pill,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              widget.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ExcelTypography.flex(
                                fontSize: 30,
                                wght: 920,
                                wdth: 108,
                                rond: 95,
                                slnt: -4,
                                letterSpacing: -0.9,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle.replaceAll('  •  Excel 2026', ''),
                              style: ExcelTypography.labelSm(
                                color: widget.accent,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            return DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: 0.58,
          minChildSize: 0.0,
          maxChildSize: 1.0,
          snap: true,
          snapSizes: const [0.58, 1.0],
          builder: (context, scrollController) {
            return ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(sheetRadius),
                topRight: Radius.circular(sheetRadius),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  color: scheme.surface.withValues(alpha: 0.96),
                  child: Column(
                    children: [
                      // Fully draggable handle & compact header zone!
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (d) =>
                            _onHandleDragUpdate(d, screenH),
                        onVerticalDragEnd: _onHandleDragEnd,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Smoothly respect status bar when sheet covers 100% height
                            SizedBox(height: topPad * expandT),
                            const SizedBox(height: 12),
                            Center(
                              child: Container(
                                width: 42,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  color: widget.accent.withValues(alpha: 0.34),
                                  borderRadius: ExcelRadius.pill,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            ExcelSpacing.pageMargin,
                            compactHeaderT > 0.3 ? 8 : 14,
                            ExcelSpacing.pageMargin,
                            bottomPad + 96,
                          ),
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Smoothly reveal mini event logo inline to the LEFT of the title
                                if (compactHeaderT > 0.02)
                                  ClipRect(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: compactHeaderT,
                                      child: Opacity(
                                        opacity: compactHeaderT,
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(right: 12),
                                          child: _buildMiniThumb(38),
                                        ),
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.name,
                                        style: ExcelTypography.flex(
                                          fontSize: 32,
                                          wght: 920,
                                          wdth: 108,
                                          rond: 95,
                                          slnt: -4,
                                          letterSpacing: -0.9,
                                          height: 1.02,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        widget.subtitle
                                            .replaceAll('  •  Excel 2026', ''),
                                        style: ExcelTypography.labelSm(
                                          color: widget.accent,
                                        ).copyWith(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                BlocBuilder<FavoritesBloc, FavoritesState>(
                                  builder: (context, favState) {
                                    final isFav =
                                        favState.isFavorite(widget.eventId);
                                    return Material(
                                      color: scheme.surfaceContainerHighest
                                          .withValues(alpha: 0.6),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () =>
                                            context.read<FavoritesBloc>().add(
                                                  ToggleFavoriteEvent(
                                                    widget.eventId,
                                                  ),
                                                ),
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: Center(
                                            child: Icon(
                                              isFav
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                      .favorite_border_rounded,
                                              color: isFav
                                                  ? widget.accent
                                                  : scheme.onSurfaceVariant,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            SizedBox(height: 14 * metaReveal),
                            if (metaReveal > 0.001)
                              ClipRect(
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  heightFactor: metaReveal,
                                  child: Opacity(
                                    opacity: metaReveal,
                                    child: _buildMetaStrip(context),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),

                            // Connected 3-button segmented bar (About | Format | Rules)
                            // + separate circular Contact icon-only button (zero overflow!)
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: widget.accent
                                          .withValues(alpha: 0.10),
                                      borderRadius: ExcelRadius.pill,
                                    ),
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final segW = constraints.maxWidth / 3;
                                        final showPill =
                                            widget.selectedTabIndex < 3;
                                        return Stack(
                                          children: [
                                            if (showPill)
                                              AnimatedPositioned(
                                                duration: const Duration(
                                                  milliseconds: 240,
                                                ),
                                                curve: ExcelMotion.easeOut,
                                                left: widget.selectedTabIndex *
                                                    segW,
                                                top: 0,
                                                bottom: 0,
                                                width: segW,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: widget.accent,
                                                    borderRadius:
                                                        ExcelRadius.pill,
                                                  ),
                                                ),
                                              ),
                                            Positioned.fill(
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: List.generate(3, (i) {
                                                  final tab =
                                                      _EventDetailScreenViewState
                                                          ._tabs[i];
                                                  final active =
                                                      widget.selectedTabIndex ==
                                                          i;
                                                  return Expanded(
                                                    child: GestureDetector(
                                                      behavior: HitTestBehavior
                                                          .opaque,
                                                      onTap: () => widget
                                                          .onTabSelected(i),
                                                      child: Center(
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .center,
                                                          children: [
                                                            HugeIcon(
                                                              icon: tab.icon,
                                                              size: 14,
                                                              color: active
                                                                  ? Colors.white
                                                                  : widget
                                                                      .accent,
                                                              strokeWidth: 2,
                                                            ),
                                                            const SizedBox(
                                                              width: 4,
                                                            ),
                                                            Flexible(
                                                              child: Text(
                                                                tab.label,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: ExcelTypography
                                                                    .labelSm(
                                                                  color: active
                                                                      ? Colors
                                                                          .white
                                                                      : widget
                                                                          .accent,
                                                                ).copyWith(
                                                                  fontSize: 12,
                                                                  height: 1.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                }),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Separate Contact icon-only circle button
                                Material(
                                  color: widget.selectedTabIndex == 3
                                      ? widget.accent
                                      : widget.accent.withValues(alpha: 0.12),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => widget.onTabSelected(3),
                                    child: SizedBox(
                                      width: 42,
                                      height: 42,
                                      child: Center(
                                        child: HugeIcon(
                                          icon:
                                              HugeIcons.strokeRoundedCall,
                                          size: 18,
                                          color: widget.selectedTabIndex == 3
                                              ? Colors.white
                                              : widget.accent,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onHorizontalDragStart: (_) {
                                setState(() => _tabDragDx = 0.0);
                              },
                              onHorizontalDragUpdate: (d) {
                                final next = (_tabDragDx + d.delta.dx)
                                    .clamp(-140.0, 140.0);
                                setState(() => _tabDragDx = next);
                              },
                              onHorizontalDragCancel: () {
                                setState(() => _tabDragDx = 0.0);
                              },
                              onHorizontalDragEnd: (details) {
                                final vx = details.primaryVelocity ?? 0.0;
                                final dx = _tabDragDx;
                                int? target;
                                if ((vx < -140 || dx < -42) &&
                                    widget.selectedTabIndex < 3) {
                                  target = widget.selectedTabIndex + 1;
                                } else if ((vx > 140 || dx > 42) &&
                                    widget.selectedTabIndex > 0) {
                                  target = widget.selectedTabIndex - 1;
                                }
                                setState(() {
                                  _tabDragDx = 0.0;
                                  if (target != null) {
                                    _tabSlideDir =
                                        target > widget.selectedTabIndex
                                            ? 1
                                            : -1;
                                  }
                                });
                                if (target != null) {
                                  HapticFeedback.selectionClick();
                                  widget.onTabSelected(target);
                                }
                              },
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: double.infinity,
                                  minHeight:
                                      MediaQuery.sizeOf(context).height * 0.48,
                                ),
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: Transform.translate(
                                    offset: Offset(_tabDragDx * 0.28, 0),
                                    child: Opacity(
                                      opacity: (1.0 -
                                              (_tabDragDx.abs() / 220.0) * 0.35)
                                          .clamp(0.65, 1.0),
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 240),
                                        switchInCurve:
                                            const Cubic(0.22, 1.0, 0.36, 1.0),
                                        switchOutCurve: Curves.easeIn,
                                        transitionBuilder: (child, anim) {
                                          final isIncoming = child.key ==
                                              ValueKey(
                                                'tab-${widget.selectedTabIndex}',
                                              );
                                          final beginX = isIncoming
                                              ? _tabSlideDir * 0.08
                                              : -_tabSlideDir * 0.08;
                                          return SlideTransition(
                                            position: Tween<Offset>(
                                              begin: Offset(beginX, 0),
                                              end: Offset.zero,
                                            ).animate(anim),
                                            child: FadeTransition(
                                              opacity: anim,
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: KeyedSubtree(
                                          key: ValueKey(
                                            'tab-${widget.selectedTabIndex}',
                                          ),
                                          child: _buildTabBody(context),
                                        ),
                                      ),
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
          },
            );
          },
        ),

        // Chunky primary accent pill CTA: stays smoothly rounded in both states,
        // and grows taller & bolder as the bottom sheet expands to full size!
        Positioned(
          left: ExcelSpacing.pageMargin,
          right: ExcelSpacing.pageMargin,
          bottom: bottomPad + ExcelSpacing.md,
          child: IgnorePointer(
            ignoring: _isDismissing,
            child: Opacity(
              opacity: (riseT * (1.0 - pullDownT)).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1.0 - riseT) * 48),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    _teamExpanded ? 30.0 : 38.0,
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: _teamExpanded ? 28 : 0,
                      sigmaY: _teamExpanded ? 28 : 0,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                      decoration: BoxDecoration(
                        color: _teamExpanded
                            ? widget.accent.withValues(alpha: 0.78)
                            : widget.accent,
                        borderRadius: BorderRadius.circular(
                          _teamExpanded ? 30.0 : 38.0,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: _teamExpanded ? 0.32 : 0.0,
                          ),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accent.withValues(alpha: 0.32),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Expressive upward-expanding Team Drawer inside the bottom pill!
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                        alignment: Alignment.bottomCenter,
                        child: _teamExpanded
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  4,
                                ),
                                child: _isLoadingTeam && _teamDetails == null
                                    ? _TeamDetailsSkeleton(accent: Colors.white)
                                    : _buildExpandedTeamDrawer(),
                              )
                            : const SizedBox.shrink(),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            _teamExpanded ? 24.0 : 38.0,
                          ),
                          onTap: (widget.isLoading || _isCheckingReg)
                              ? null
                              : _onRegisterTap,
                          child: Stack(
                        children: [
                          // Smooth left-to-right liquid color sweep on tap
                          if (_isSweepingRegister)
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: _registerSweepController,
                                builder: (context, _) {
                                  final sweep = const Cubic(0.22, 1.0, 0.36, 1.0)
                                      .transform(_registerSweepController.value);
                                  return FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: sweep,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withValues(alpha: 0.22),
                                            Colors.white.withValues(alpha: 0.36),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    lerpDouble(12.0, 17.0, expandT)!,
                    10,
                    lerpDouble(12.0, 17.0, expandT)!,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isCheckingReg
                                  ? 'CHECKING STATUS…'
                                  : (_liveRegistered || widget.isRegistered)
                                      ? (_teamDetails != null
                                          ? 'TEAM CODE: ${_teamDetails!['id']}'
                                          : (_isLoadingTeam
                                              ? 'LOADING TEAM…'
                                              : 'REGISTERED'))
                                      : 'REGISTER NOW',
                              style: ExcelTypography.flex(
                                fontSize: lerpDouble(18.0, 22.0, expandT)!,
                                wght: 920,
                                wdth: 112,
                                rond: 100,
                                slnt: -4,
                                letterSpacing: -0.5,
                                height: 1.05,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isCheckingReg
                                  ? 'Verifying registration details'
                                  : (_liveRegistered || widget.isRegistered)
                                      ? (_teamDetails != null
                                          ? (_teamExpanded
                                              ? 'Tap to collapse team'
                                              : '${_teamDetails!['name'] ?? 'Your Team'}  •  Tap to view team')
                                          : (_isLoadingTeam
                                              ? 'Fetching your team code & members…'
                                              : 'You are registered for this event'))
                                      : '${widget.feeLabel == '₹0' ? 'Entry Free' : 'Fee ${widget.feeLabel}'}  •  ${widget.prizeLabel} Pool',
                              style: ExcelTypography.labelSm(
                                color: Colors.white.withValues(alpha: 0.90),
                              ).copyWith(
                                fontSize: lerpDouble(11.5, 12.5, expandT)!,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if ((_liveRegistered || widget.isRegistered) &&
                          _teamDetails != null) ...[
                        GestureDetector(
                          onTap: () => showEventQrDialog(
                            context,
                            eventId: widget.eventId,
                            eventName: widget.name,
                            accent: widget.accent,
                            teamCode: _teamDetails?['id']?.toString(),
                          ),
                          child: Container(
                            width: lerpDouble(46.0, 52.0, expandT)!,
                            height: lerpDouble(46.0, 52.0, expandT)!,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                            child: Center(
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedQrCode,
                                color: Colors.white,
                                size: lerpDouble(20.0, 22.0, expandT)!,
                                strokeWidth: 2.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            final code = _teamDetails?['id']?.toString() ?? '';
                            if (code.isNotEmpty) _copyTeamCode(code);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: lerpDouble(46.0, 52.0, expandT)!,
                            height: lerpDouble(46.0, 52.0, expandT)!,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _justCopied
                                  ? const Color(0xFF16A34A)
                                  : Colors.white.withValues(alpha: 0.24),
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(scale: anim, child: child),
                                child: Icon(
                                  _justCopied
                                      ? Icons.check_rounded
                                      : Icons.copy_rounded,
                                  key: ValueKey('quick-copy-$_justCopied'),
                                  color: Colors.white,
                                  size: lerpDouble(20.0, 22.0, expandT)!,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Container(
                        width: lerpDouble(46.0, 52.0, expandT)!,
                        height: lerpDouble(46.0, 52.0, expandT)!,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: Center(
                          child: (widget.isLoading ||
                                  _isCheckingReg ||
                                  _isLoadingTeam)
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: widget.accent,
                                  ),
                                )
                              : AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(scale: anim, child: child),
                                  child: Icon(
                                    (_liveRegistered || widget.isRegistered)
                                        ? (_teamDetails != null
                                            ? (_teamExpanded
                                                ? Icons.keyboard_arrow_down_rounded
                                                : Icons.keyboard_arrow_up_rounded)
                                            : Icons.check_rounded)
                                        : Icons.arrow_forward_rounded,
                                    key: ValueKey(
                                      'cta-icon-$_teamExpanded-$_liveRegistered-${_teamDetails != null}',
                                    ),
                                    color: widget.accent,
                                    size: lerpDouble(22.0, 24.0, expandT)!,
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
                ],
              ),
            ),
          ),
        ),
      ),
      ),
      ),
        ),
            ],
          );
        },
      ),
    );
  }

  /// Three-line, text-only metadata summary revealed in the expanded/fullscreen
  /// sheet, where the 6 frosted hero pills fade away.
  Widget _buildMetaStrip(BuildContext context) {
    final scheme = context.excelColors;

    Widget item(String label, String value) {
      return Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$label: ',
                style: ExcelTypography.labelSm(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: value,
                style: ExcelTypography.flex(
                  fontSize: 12.5,
                  wght: 840,
                  wdth: 100,
                  rond: 40,
                  slnt: -2,
                  color: scheme.onSurface,
                  tabularNums: true,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            item('Date', widget.dateLabel),
            const SizedBox(width: 10),
            item('Time', widget.timeLabel),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            item('Venue', widget.venueLabel),
            const SizedBox(width: 10),
            item('Prize', widget.prizeLabel),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            item('Entry', widget.feeLabel),
            const SizedBox(width: 10),
            item('Team', widget.teamLabel),
          ],
        ),
      ],
    );
  }

  Widget _buildTabBody(BuildContext context) {
    final scheme = context.excelColors;

    if (widget.selectedTabIndex == 1 || widget.selectedTabIndex == 2) {
      final isFormat = widget.selectedTabIndex == 1;
      final raw = isFormat ? widget.formatText : widget.rulesText;
      final lines = raw
          .split('\n')
          .map((l) => l.trim().replaceFirst(RegExp(r'^[-•*]\s*'), ''))
          .where((l) => l.isNotEmpty)
          .toList();
      final items = lines.isNotEmpty
          ? lines
          : isFormat
              ? [
                  'Round structure and checkpoints will be announced soon.',
                  'Arrive 15 minutes before reporting time at ${widget.venueLabel}.',
                ]
              : [
                  'Bring a valid college ID card to the venue.',
                  'Decisions of the judges and coordinators are final.',
                ];

      final headingRegex = RegExp(
        r'^(round|phase|stage|day|part|section|level)\s*\d*\s*[:\-–—]?$|.+:\s*$',
        caseSensitive: false,
      );
      final widgets = <Widget>[];

      for (final line in items) {
        final isHeading = line.length <= 42 && headingRegex.hasMatch(line);
        if (isHeading) {
          if (widgets.isNotEmpty) {
            widgets.add(const SizedBox(height: 8));
          }
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                line.replaceFirst(RegExp(r'[:\-–—]\s*$'), ''),
                style: ExcelTypography.flex(
                  fontSize: 15,
                  wght: 840,
                  wdth: 104,
                  rond: 70,
                  slnt: -2,
                  color: widget.accent,
                ),
              ),
            ),
          );
        } else {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      line,
                      style: ExcelTypography.bodyMd(
                        color: scheme.onSurfaceVariant,
                      ).copyWith(height: 1.48),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isFormat ? 'Event Format' : 'Rules & Guidelines',
            style: ExcelTypography.flex(
              fontSize: 18,
              wght: 820,
              wdth: 104,
              rond: 70,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ...widgets,
        ],
      );
    }

    if (widget.selectedTabIndex == 3) {
      final heads = <dynamic>[
        if (widget.eventHead1 != null) widget.eventHead1,
        if (widget.eventHead2 != null) widget.eventHead2,
      ];
      const coordAccents = [
        Color(0xFFC81D5E), // Magenta
        Color(0xFF006978), // Teal
        Color(0xFFC8430E), // Coral
        Color(0xFF5B35B5), // Violet
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Event Coordinators',
            style: ExcelTypography.flex(
              fontSize: 18,
              wght: 820,
              wdth: 104,
              rond: 70,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          if (heads.isEmpty)
            _CoordinatorRow(
              name: 'Excel Support Desk',
              subtitle: 'support@excelmec.org',
              accent: coordAccents[0],
              onMail: () => launchUrl(Uri.parse('mailto:support@excelmec.org')),
            )
          else
            ...List.generate(heads.length, (i) {
              final h = heads[i];
              final cAccent = coordAccents[i % coordAccents.length];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CoordinatorRow(
                  name: '${h.name}',
                  subtitle: '${h.email}',
                  accent: cAccent,
                  onMail: () => launchUrl(Uri.parse('mailto:${h.email}')),
                ),
              );
            }),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.typeLabel} Overview',
          style: ExcelTypography.flex(
            fontSize: 17,
            wght: 800,
            wdth: 102,
            rond: 60,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.about.isNotEmpty
              ? widget.about
              : 'Join us for this exciting ${widget.typeLabel} experience at MEC Kochi.',
          style: ExcelTypography.bodyMd(
            color: scheme.onSurfaceVariant,
          ).copyWith(height: 1.55),
        ),
        if (_results != null && _results!.results.isNotEmpty) ...[
          const SizedBox(height: 18),
          EventResultsCard(
            data: _results!,
            accent: widget.accent,
          ),
        ],
      ],
    );
  }
}

class _CoordinatorRow extends StatelessWidget {
  final String name;
  final String subtitle;
  final Color accent;
  final VoidCallback onMail;

  const _CoordinatorRow({
    required this.name,
    required this.subtitle,
    required this.accent,
    required this.onMail,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: ExcelRadius.xlAll,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'E',
                style: ExcelTypography.flex(
                  fontSize: 19,
                  wght: 860,
                  wdth: 106,
                  rond: 100,
                  color: accent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: ExcelTypography.flex(
                    fontSize: 21,
                    wght: 860,
                    wdth: 106,
                    rond: 85,
                    slnt: -3,
                    letterSpacing: -0.4,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ExcelTypography.bodySm(
                    color: scheme.onSurfaceVariant,
                  ).copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Material(
            color: accent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onMail,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: Icon(
                    Icons.mail_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final double opacity;

  const _HeroStatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    this.opacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final crispAccent = Color.lerp(accent, const Color(0xFF1A1022), 0.36)!;
    final sigma = 26.0 * opacity;

    return ClipRRect(
      borderRadius: ExcelRadius.lgAll,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(Colors.white, accent, 0.14)!
                    .withValues(alpha: 0.78 * opacity),
                Color.lerp(Colors.white, accent, 0.26)!
                    .withValues(alpha: 0.68 * opacity),
              ],
            ),
            borderRadius: ExcelRadius.lgAll,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.80 * opacity),
              width: 0.9,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 12.5,
                    color: crispAccent.withValues(alpha: opacity),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ExcelTypography.labelSm(
                        color: crispAccent.withValues(alpha: opacity),
                      ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              _MarqueeText(
                text: value,
                style: ExcelTypography.flex(
                  fontSize: 13.5,
                  wght: 820,
                  wdth: 100,
                  rond: 40,
                  color: const Color(0xFF140E1A).withValues(alpha: opacity),
                  tabularNums: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Auto-detecting horizontal marquee: short text stays static; long overflowing
/// values smoothly glide back & forth after a calm pause.
class _MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const _MarqueeText({required this.text, required this.style});

  @override
  State<_MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<_MarqueeText> {
  final ScrollController _controller = ScrollController();
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
  }

  Future<void> _maybeStart() async {
    if (_running || !mounted || !_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    if (max <= 2.0) return;
    _running = true;
    while (mounted && _controller.hasClients) {
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted || !_controller.hasClients) break;
      final durationMs = (max * 38).clamp(1200.0, 4800.0).round();
      await _controller.animateTo(
        max,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted || !_controller.hasClients) break;
      await _controller.animateTo(
        0,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );
    }
    _running = false;
  }

  @override
  void dispose() {
    _running = false;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Text(
        widget.text,
        maxLines: 1,
        softWrap: false,
        style: widget.style,
      ),
    );
  }
}

/// Pulsing translucent skeleton placeholder matching the expanded Team drawer.
class _TeamDetailsSkeleton extends StatefulWidget {
  final Color accent;

  const _TeamDetailsSkeleton({required this.accent});

  @override
  State<_TeamDetailsSkeleton> createState() => _TeamDetailsSkeletonState();
}

class _TeamDetailsSkeletonState extends State<_TeamDetailsSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final alpha = 0.14 + 0.14 * _pulse.value;
        final bar = widget.accent.withValues(alpha: alpha);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 132,
                  height: 16,
                  decoration: BoxDecoration(
                    color: bar,
                    borderRadius: ExcelRadius.pill,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 72,
                  height: 24,
                  decoration: BoxDecoration(
                    color: bar,
                    borderRadius: ExcelRadius.pill,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: bar, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 116,
                  height: 12,
                  decoration: BoxDecoration(
                    color: bar,
                    borderRadius: ExcelRadius.pill,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/event_logo_service.dart';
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
import 'package:excelapp2025/features/profile/view/create_acc_screen.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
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
      ),
    );
  }
}

class EventDetailScreenView extends StatefulWidget {
  final EventModel? previewEvent;
  final Animation<double>? routeAnimation;

  const EventDetailScreenView({
    super.key,
    this.previewEvent,
    this.routeAnimation,
  });

  @override
  State<EventDetailScreenView> createState() => _EventDetailScreenViewState();
}

class _EventDetailScreenViewState extends State<EventDetailScreenView> {
  static final DateFormat _dateFmt = DateFormat('MMM dd');
  static final DateFormat _timeFmt = DateFormat('h:mm a');
  static final NumberFormat _prizeFmt = NumberFormat('#,##,###');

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
              final datetime = (loadedEvent?.datetime ?? preview!.datetime)
                  .toLocal();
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
              final isEnded = loadedEvent?.isEnded ?? preview?.isEnded ?? false;
              final isRegistrationClosed =
                  loadedEvent?.isRegistrationClosed ?? isEnded;
              final needRegistration =
                  loadedEvent?.needRegistration ??
                      preview?.needRegistration ??
                      true;
              final buttonLabel = (loadedEvent?.button ?? '').trim();
              final eventStatus = (loadedEvent?.eventStatus ?? '').trim();
              final day = loadedEvent?.day ?? preview?.day;
              final numberOfRounds = loadedEvent?.numberOfRounds ?? 0;
              final currentRound = loadedEvent?.currentRound;
              final referralPoints = loadedEvent?.referralPoints ?? 0;
              final needVolunteerForm =
                  loadedEvent?.needVolunteerForm ??
                      preview?.needVolunteerForm ??
                      false;
              final rounds = loadedEvent?.rounds ?? const <Round>[];

              final accent =
                  preview != null ? eventAccentColor(preview) : scheme.primary;

              return _EventDetailSheetLayout(
                eventId: id,
                name: name,
                icon: icon,
                subtitle: formatEventCategory(category),
                typeLabel: eventType.isNotEmpty
                    ? eventType[0].toUpperCase() + eventType.substring(1)
                    : 'Event',
                dateLabel: _dateFmt.format(datetime),
                timeLabel: _timeFmt.format(datetime),
                venueLabel: venue.split(',').first.trim(),
                feeLabel: entryFee > 0 ? '₹$entryFee' : '₹0',
                prizeLabel: (prizeMoney != null && prizeMoney > 0)
                    ? '₹${_prizeFmt.format(prizeMoney)}'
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
                selectedTabIndex: _selectedTabIndex,
                onTabSelected: (i) {
                  if (i != _selectedTabIndex) {
                    setState(() => _selectedTabIndex = i);
                  }
                },
                isRegistered: isRegistered,
                isEnded: isEnded,
                isRegistrationClosed: isRegistrationClosed,
                needRegistration: needRegistration,
                buttonLabel: buttonLabel,
                eventStatus: eventStatus,
                day: day,
                numberOfRounds: numberOfRounds,
                currentRound: currentRound,
                referralPoints: referralPoints,
                needVolunteerForm: needVolunteerForm,
                rounds: rounds,
                registrationData: loadedEvent?.registration,
                isLoading: isLoading,
                onRegister: () {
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
  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;
  final bool isRegistered;
  final bool isEnded;
  final bool isRegistrationClosed;
  final bool needRegistration;
  final String buttonLabel;
  final String eventStatus;
  final int? day;
  final int numberOfRounds;
  final int? currentRound;
  final int referralPoints;
  final bool needVolunteerForm;
  final List<Round> rounds;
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
    required this.selectedTabIndex,
    required this.onTabSelected,
    required this.isRegistered,
    this.isEnded = false,
    this.isRegistrationClosed = false,
    this.needRegistration = true,
    this.buttonLabel = '',
    this.eventStatus = '',
    this.day,
    this.numberOfRounds = 0,
    this.currentRound,
    this.referralPoints = 0,
    this.needVolunteerForm = false,
    this.rounds = const [],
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
  static final RegExp _bulletPrefixRe = RegExp(r'^[-•*]\s*');
  static final RegExp _headingRe = RegExp(
    r'^(round|phase|stage|day|part|section|level)\s*\d*\s*[:\-–—]?$|.+:\s*$',
    caseSensitive: false,
  );
  static final RegExp _trailingPunctRe = RegExp(r'[:\-–—]\s*$');

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  late final AnimationController _registerSweepController;

  // ValueNotifiers isolate 120Hz sheet drag and horizontal tab swipe
  // so the inner ListView and tab content NEVER rebuild during gestures!
  final ValueNotifier<double> _sheetExtent = ValueNotifier<double>(0.58);
  final ValueNotifier<double> _tabDragDx = ValueNotifier<double>(0.0);

  late final Animation<double> _sheetRiseAnim;
  late final Listenable _overlayListenable;

  bool _isDismissing = false;
  int _tabSlideDir = 1;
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
      duration: const Duration(milliseconds: 1100),
    );
    _sheetRiseAnim = widget.routeAnimation != null
        ? CurvedAnimation(
            parent: widget.routeAnimation!,
            curve: const Cubic(0.05, 0.7, 0.1, 1.0),
          )
        : const AlwaysStoppedAnimation<double>(1.0);
    _overlayListenable = Listenable.merge([_sheetRiseAnim, _sheetExtent]);

    final cachedStatus =
        TeamResultRepo.getCachedRegistrationStatus(widget.eventId);
    final cachedTeamId = (cachedStatus?['teamId'] as int?) ??
        _extractTeamId(widget.registrationData);
    final cachedTeam = cachedTeamId != null
        ? TeamResultRepo.getCachedTeamDetails(cachedTeamId)
        : null;

    if (cachedStatus != null) {
      _liveRegistered =
          cachedStatus['registered'] == true || widget.isRegistered;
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
    if (widget.selectedTabIndex != oldWidget.selectedTabIndex) {
      _tabSlideDir =
          widget.selectedTabIndex > oldWidget.selectedTabIndex ? 1 : -1;
    }
    if (widget.registrationData != oldWidget.registrationData &&
        widget.registrationData != null) {
      _loadRegistrationAndTeam();
    }
  }

  @override
  void dispose() {
    _registerSweepController.dispose();
    _sheetController.removeListener(_onExtentChanged);
    _sheetController.dispose();
    _sheetExtent.dispose();
    _tabDragDx.dispose();
    super.dispose();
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
          _isLoadingTeam =
              isReg && isTeamEvent && teamId != null && _teamDetails == null;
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
    } catch (_) {}
  }

  void _onExtentChanged() {
    if (!mounted || _isDismissing) return;
    final extent = _sheetController.size;
    // Zero-height viewports can produce NaN extents; never propagate NaN into
    // Offset/Radius/Positioned (causes infinite-size RenderFlex cascades).
    if (!extent.isFinite) return;
    if ((extent - _sheetExtent.value).abs() > 0.001) {
      _sheetExtent.value = extent;
    }
    if (!_isPointerDown && extent <= 0.30) {
      _dismiss();
    }
  }

  void _dismiss() {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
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
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _loadRegistrationAndTeam();
      });
    }
  }

  void _onHandleDragUpdate(DragUpdateDetails details, double screenH) {
    if (!_sheetController.isAttached || !screenH.isFinite || screenH <= 0) return;
    final current = _sheetController.size;
    if (!current.isFinite) return;
    final next = (current - details.delta.dy / screenH).clamp(0.0, 1.0);
    _sheetController.jumpTo(next);
  }

  void _onHandleDragEnd(DragEndDetails details) {
    if (!_sheetController.isAttached) return;
    final size = _sheetController.size;
    if (!size.isFinite) return;
    final vel = details.primaryVelocity ?? 0;
    if (vel > 650 || size < 0.36) {
      _dismiss();
    } else if (vel < -450 || size > 0.74) {
      _sheetController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 340),
        curve: const Cubic(0.05, 0.7, 0.1, 1.0),
      );
    } else {
      _sheetController.animateTo(
        0.58,
        duration: const Duration(milliseconds: 340),
        curve: const Cubic(0.05, 0.7, 0.1, 1.0),
      );
    }
  }

  Widget _buildHeroPhoto() {
    final thumbUrl = EventLogoService.resolveUrl(
      eventId: widget.eventId,
      eventName: widget.name,
    );
    final hdUrl = EventLogoService.resolveHdUrl(
      eventId: widget.eventId,
      eventName: widget.name,
    );

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          // Base layer stays mounted permanently so there is never a black
          // frame while the 768x768 HD texture downloads or decodes.
          CachedImage(
            imageUrl: thumbUrl,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            skipResize: true,
          ),
          // HD layer fades in only after its first decoded GPU frame is ready.
          CachedImage(
            imageUrl: hdUrl,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            skipResize: true,
            placeholder: const SizedBox.shrink(),
            errorWidget: const SizedBox.shrink(),
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return AnimatedOpacity(
                opacity: frame == null ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: child,
              );
            },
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
      ),
    );
  }

  Widget _buildMiniThumb(double size) {
    final logoUrl = EventLogoService.resolveUrl(
      eventId: widget.eventId,
      eventName: widget.name,
    );
    final child = CachedImage(
      imageUrl: logoUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ColoredBox(color: Colors.black, child: child),
    );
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

  /// Blur-free, ticker-free 2x3 hero stat pills (no BackdropFilter, no
  /// ScrollController / saveLayer per pill). Built ONCE per build() and faded
  /// as a single Opacity layer while the sheet moves.
  Widget _buildHeroStatPills() {
    Widget pill(IconData icon, String label, String value, Color accent) {
      final crispAccent = Color.lerp(accent, const Color(0xFF1A1022), 0.36)!;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(Colors.white, accent, 0.14)!.withValues(alpha: 0.84),
              Color.lerp(Colors.white, accent, 0.26)!.withValues(alpha: 0.76),
            ],
          ),
          borderRadius: ExcelRadius.lgAll,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.80),
            width: 0.9,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon, size: 12.5, color: crispAccent),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ExcelTypography.labelSm(
                      color: crispAccent,
                    ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ExcelTypography.flex(
                fontSize: 13.5,
                wght: 820,
                wdth: 100,
                rond: 40,
                color: const Color(0xFF140E1A),
                tabularNums: true,
              ),
            ),
          ],
        ),
      );
    }

    final displayFee =
        (widget.feeLabel.trim().isEmpty || widget.feeLabel == '₹0')
            ? 'Free'
            : widget.feeLabel;
    final hasPrize = widget.prizeLabel.trim().isNotEmpty &&
        widget.prizeLabel.toLowerCase() != 'free';
    final secondRow = <Widget>[
      Expanded(
        child: pill(
          Icons.payments_outlined,
          'Entry Fee',
          displayFee,
          const Color(0xFF6B46C1),
        ),
      ),
      if (hasPrize)
        Expanded(
          child: pill(
            Icons.emoji_events_outlined,
            'Prize',
            widget.prizeLabel,
            const Color(0xFFC2820A),
          ),
        ),
      Expanded(
        child: pill(
          Icons.groups_outlined,
          'Team',
          widget.teamLabel,
          const Color(0xFFB83280),
        ),
      ),
    ];
    final spacedSecondRow = <Widget>[];
    for (var i = 0; i < secondRow.length; i++) {
      if (i > 0) spacedSecondRow.add(const SizedBox(width: 8));
      spacedSecondRow.add(secondRow[i]);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: pill(
                Icons.calendar_today_rounded,
                'Date',
                widget.dateLabel,
                const Color(0xFFC81D5E),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: pill(
                Icons.schedule_rounded,
                'Time',
                widget.timeLabel,
                const Color(0xFFD95B26),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: pill(
                Icons.location_on_outlined,
                'Venue',
                widget.venueLabel,
                const Color(0xFF007A8C),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: spacedSecondRow),
      ],
    );
  }

  Widget _buildSheet(
    BuildContext context,
    ColorScheme scheme,
    double topPad,
    double bottomPad,
    Widget miniThumb,
    Widget metaStrip,
    Widget tabBodySwitcher,
  ) {
    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.58,
      minChildSize: 0.0,
      maxChildSize: 1.0,
      snap: true,
      snapSizes: const [0.58, 1.0],
      builder: (context, scrollController) {
        // Rounded top corners MUST be applied to the sheet's own content (not
        // outside DraggableScrollableSheet) so the radius sits at the sheet's
        // top edge instead of the top of the screen!
        final sheetContent = Container(
          color: scheme.surface,
          child: Column(
            children: [
              // Fully draggable handle & compact header zone (extent isolated!)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (d) => _onHandleDragUpdate(
                  d,
                  MediaQuery.sizeOf(context).height,
                ),
                onVerticalDragEnd: _onHandleDragEnd,
                child: ValueListenableBuilder<double>(
                  valueListenable: _sheetExtent,
                  builder: (context, extent, _) {
                    final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                    );
                  },
                ),
              ),
              Expanded(
                child: RepaintBoundary(
                  child: ListView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      ExcelSpacing.pageMargin,
                      14,
                      ExcelSpacing.pageMargin,
                      bottomPad + 96,
                    ),
                    children: [
                      ValueListenableBuilder<double>(
                        valueListenable: _sheetExtent,
                        child: miniThumb,
                        builder: (context, extent, thumb) {
                          final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
                          final compactHeaderT =
                              ((expandT - 0.55) / 0.45).clamp(0.0, 1.0);
                          final metaReveal = const Cubic(0.22, 1.0, 0.36, 1.0)
                              .transform(
                            ((expandT - 0.42) / 0.58).clamp(0.0, 1.0),
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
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
                                            child: thumb,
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
                                          widget.subtitle,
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
                                      child: metaStrip,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // Connected 3-button segmented bar + circular Contact button
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: widget.accent.withValues(alpha: 0.10),
                                borderRadius: ExcelRadius.pill,
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final segW = constraints.maxWidth / 3;
                                  final showPill = widget.selectedTabIndex < 3;
                                  final clampedIdx =
                                      widget.selectedTabIndex.clamp(0, 2);
                                  return Stack(
                                    children: [
                                      AnimatedPositioned(
                                        duration:
                                            const Duration(milliseconds: 240),
                                        curve: ExcelMotion.easeOut,
                                        left: clampedIdx * segW,
                                        top: 0,
                                        bottom: 0,
                                        width: segW,
                                        child: AnimatedOpacity(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          opacity: showPill ? 1.0 : 0.0,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: widget.accent,
                                              borderRadius: ExcelRadius.pill,
                                            ),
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
                                                widget.selectedTabIndex == i;
                                            return Expanded(
                                              child: GestureDetector(
                                                behavior: HitTestBehavior.opaque,
                                                onTap: () =>
                                                    widget.onTabSelected(i),
                                                child: Center(
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.center,
                                                    children: [
                                                      HugeIcon(
                                                        icon: tab.icon,
                                                        size: 14,
                                                        color: active
                                                            ? Colors.white
                                                            : widget.accent,
                                                        strokeWidth: 2,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Flexible(
                                                        child: Text(
                                                          tab.label,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: ExcelTypography
                                                              .labelSm(
                                                            color: active
                                                                ? Colors.white
                                                                : widget.accent,
                                                          ).copyWith(
                                                            fontSize: 12,
                                                            height: 1.0,
                                                            fontWeight:
                                                                FontWeight.w700,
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
                                    icon: HugeIcons.strokeRoundedCall,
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

                      // Tab swipe: ValueNotifier drives only Transform + Opacity;
                      // tabBodySwitcher is passed as a cached child (0 rebuilds).
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (_) => _tabDragDx.value = 0.0,
                        onHorizontalDragUpdate: (d) {
                          _tabDragDx.value =
                              (_tabDragDx.value + d.delta.dx).clamp(-140.0, 140.0);
                        },
                        onHorizontalDragCancel: () => _tabDragDx.value = 0.0,
                        onHorizontalDragEnd: (details) {
                          final vx = details.primaryVelocity ?? 0.0;
                          final dx = _tabDragDx.value;
                          int? target;
                          if ((vx < -140 || dx < -42) &&
                              widget.selectedTabIndex < 3) {
                            target = widget.selectedTabIndex + 1;
                          } else if ((vx > 140 || dx > 42) &&
                              widget.selectedTabIndex > 0) {
                            target = widget.selectedTabIndex - 1;
                          }
                          _tabDragDx.value = 0.0;
                          if (target != null) {
                            _tabSlideDir =
                                target > widget.selectedTabIndex ? 1 : -1;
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
                            child: ValueListenableBuilder<double>(
                              valueListenable: _tabDragDx,
                              child: tabBodySwitcher,
                              builder: (_, dx, body) => Transform.translate(
                                offset: Offset(dx * 0.28, 0),
                                child: Opacity(
                                  opacity:
                                      (1.0 - (dx.abs() / 220.0) * 0.35).clamp(
                                    0.65,
                                    1.0,
                                  ),
                                  child: body,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

        return ValueListenableBuilder<double>(
          valueListenable: _sheetExtent,
          child: sheetContent,
          builder: (context, extent, content) {
            final radius = lerpDouble(
              32.0,
              0.0,
              ((extent - 0.58) / 0.42).clamp(0.0, 1.0),
            )!;
            return ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(radius),
                topRight: Radius.circular(radius),
              ),
              child: content,
            );
          },
        );
      },
    );
  }

  Widget _buildCta(
    BuildContext context,
    double bottomPad,
    Widget teamDrawer,
  ) {
    return Positioned(
      left: ExcelSpacing.pageMargin,
      right: ExcelSpacing.pageMargin,
      bottom: bottomPad + ExcelSpacing.md,
      child: IgnorePointer(
        ignoring: _isDismissing,
        child: AnimatedBuilder(
          animation: _overlayListenable,
          child: teamDrawer,
          builder: (context, drawer) {
            final riseT = _sheetRiseAnim.value;
            final extent = _sheetExtent.value;
            final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
            final pullDownT = ((0.58 - extent) / 0.34).clamp(0.0, 1.0);
            final radius = _teamExpanded ? 30.0 : 38.0;
            final isReg = _liveRegistered || widget.isRegistered;
            final isEndedOrClosed =
                !isReg && (widget.isEnded || widget.isRegistrationClosed);
            final isOpenEntry = !isReg && !isEndedOrClosed && !widget.needRegistration;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final scheme = context.excelColors;

            final Color ctaBg = isEndedOrClosed
                ? (isDark ? const Color(0xFF23212D) : const Color(0xFFE7E3EE))
                : (isOpenEntry
                    ? Color.lerp(
                        isDark ? const Color(0xFF1A1822) : Colors.white,
                        widget.accent,
                        isDark ? 0.22 : 0.14,
                      )!
                    : widget.accent);
            final Color ctaTitleColor = isEndedOrClosed
                ? scheme.onSurfaceVariant
                : (isOpenEntry ? widget.accent : Colors.white);
            final Color ctaSubtitleColor = isEndedOrClosed
                ? scheme.onSurfaceVariant.withValues(alpha: 0.72)
                : (isOpenEntry
                    ? scheme.onSurfaceVariant
                    : Colors.white.withValues(alpha: 0.90));
            final Border? ctaBorder = isEndedOrClosed
                ? Border.all(
                    color: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: isDark ? 0.12 : 0.08),
                    width: 1.0,
                  )
                : (isOpenEntry
                    ? Border.all(
                        color: widget.accent.withValues(alpha: 0.35),
                        width: 1.1,
                      )
                    : null);
            final Color trailingBg = isEndedOrClosed
                ? (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06))
                : (isOpenEntry
                    ? widget.accent.withValues(alpha: 0.16)
                    : Colors.white);
            final Color trailingIconColor = isEndedOrClosed
                ? scheme.onSurfaceVariant
                : widget.accent;

            return Opacity(
              opacity: (riseT * (1.0 - pullDownT)).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1.0 - riseT) * 48),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ctaBg,
                      borderRadius: BorderRadius.circular(radius),
                      border: ctaBorder,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: ExcelMotion.easeOut,
                          alignment: Alignment.bottomCenter,
                          child: drawer!,
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              _teamExpanded ? 24.0 : 38.0,
                            ),
                            onTap: (widget.isLoading ||
                                    _isCheckingReg ||
                                    (!(_liveRegistered ||
                                            widget.isRegistered) &&
                                        (widget.isEnded ||
                                            widget.isRegistrationClosed ||
                                            !widget.needRegistration)))
                                ? null
                                : _onRegisterTap,
                            child: Stack(
                              children: [
                                if (_isSweepingRegister)
                                  Positioned.fill(
                                    child: AnimatedBuilder(
                                      animation: _registerSweepController,
                                      builder: (context, _) {
                                        final sweep =
                                            const Cubic(0.22, 1.0, 0.36, 1.0)
                                                .transform(
                                          _registerSweepController.value,
                                        );
                                        return FractionallySizedBox(
                                          alignment: Alignment.centerLeft,
                                          widthFactor: sweep,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Colors.white
                                                      .withValues(alpha: 0.22),
                                                  Colors.white
                                                      .withValues(alpha: 0.36),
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _isCheckingReg
                                                  ? 'CHECKING STATUS…'
                                                  : (_liveRegistered ||
                                                          widget.isRegistered)
                                                      ? (_teamDetails != null
                                                          ? 'TEAM CODE: ${_teamDetails!['id']}'
                                                          : (_isLoadingTeam
                                                              ? 'LOADING TEAM…'
                                                              : 'REGISTERED'))
                                                      : widget.isEnded
                                                          ? 'EVENT ENDED'
                                                          : widget.isRegistrationClosed
                                                              ? 'REG CLOSED'
                                                              : !widget.needRegistration
                                                                  ? 'OPEN ENTRY'
                                                                  : (widget.buttonLabel.isNotEmpty
                                                                      ? widget.buttonLabel.toUpperCase()
                                                                      : 'REGISTER NOW'),
                                              style: ExcelTypography.flex(
                                                fontSize: lerpDouble(
                                                  18.0,
                                                  22.0,
                                                  expandT,
                                                )!,
                                                wght: 920,
                                                wdth: 112,
                                                rond: 100,
                                                slnt: -4,
                                                letterSpacing: -0.5,
                                                height: 1.05,
                                                color: ctaTitleColor,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _isCheckingReg
                                                  ? 'Verifying registration details'
                                                  : (_liveRegistered ||
                                                          widget.isRegistered)
                                                      ? (_teamDetails != null
                                                          ? (_teamExpanded
                                                              ? 'Tap to collapse team'
                                                              : '${_teamDetails!['name'] ?? 'Your Team'}  •  Tap to view team')
                                                          : (_isLoadingTeam
                                                              ? 'Fetching your team code & members…'
                                                              : 'You are registered for this event'))
                                                      : widget.isEnded
                                                          ? 'This event has concluded'
                                                          : widget.isRegistrationClosed
                                                              ? 'Registrations are now closed'
                                                              : !widget.needRegistration
                                                                  ? 'No registration required'
                                                                  : () {
                                                                      final hasFee = widget
                                                                              .feeLabel
                                                                              .trim()
                                                                              .isNotEmpty &&
                                                                          widget.feeLabel !=
                                                                              '₹0';
                                                                      final hasPrize = widget
                                                                              .prizeLabel
                                                                              .trim()
                                                                              .isNotEmpty &&
                                                                          widget.prizeLabel
                                                                                  .toLowerCase() !=
                                                                              'free';
                                                                      final feePart = hasFee
                                                                          ? 'Fee ${widget.feeLabel}'
                                                                          : 'Entry Free';
                                                                      return hasPrize
                                                                          ? '$feePart  •  ${widget.prizeLabel} Pool'
                                                                          : feePart;
                                                                    }(),
                                              style: ExcelTypography.labelSm(
                                                color: ctaSubtitleColor,
                                              ).copyWith(
                                                fontSize: lerpDouble(
                                                  11.5,
                                                  12.5,
                                                  expandT,
                                                )!,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if ((_liveRegistered ||
                                              widget.isRegistered) &&
                                          _teamDetails != null) ...[
                                        GestureDetector(
                                          onTap: () => showEventQrDialog(
                                            context,
                                            eventId: widget.eventId,
                                            eventName: widget.name,
                                            accent: widget.accent,
                                            teamCode:
                                                _teamDetails?['id']?.toString(),
                                          ),
                                          child: Container(
                                            width: lerpDouble(46.0, 52.0, expandT)!,
                                            height:
                                                lerpDouble(46.0, 52.0, expandT)!,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color:
                                                  Colors.white.withValues(alpha: 0.24),
                                            ),
                                            child: Center(
                                              child: HugeIcon(
                                                icon: HugeIcons
                                                    .strokeRoundedQrCode,
                                                color: Colors.white,
                                                size: lerpDouble(
                                                  20.0,
                                                  22.0,
                                                  expandT,
                                                )!,
                                                strokeWidth: 2.2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () {
                                            final code = _teamDetails?['id']
                                                    ?.toString() ??
                                                '';
                                            if (code.isNotEmpty) {
                                              _copyTeamCode(code);
                                            }
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            width: lerpDouble(
                                              46.0,
                                              52.0,
                                              expandT,
                                            )!,
                                            height: lerpDouble(
                                              46.0,
                                              52.0,
                                              expandT,
                                            )!,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _justCopied
                                                  ? const Color(0xFF16A34A)
                                                  : Colors.white
                                                      .withValues(alpha: 0.24),
                                            ),
                                            child: Center(
                                              child: AnimatedSwitcher(
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                transitionBuilder: (child, anim) =>
                                                    ScaleTransition(
                                                  scale: anim,
                                                  child: child,
                                                ),
                                                child: Icon(
                                                  _justCopied
                                                      ? Icons.check_rounded
                                                      : Icons.copy_rounded,
                                                  key: ValueKey(
                                                    'quick-copy-$_justCopied',
                                                  ),
                                                  color: Colors.white,
                                                  size: lerpDouble(
                                                    20.0,
                                                    22.0,
                                                    expandT,
                                                  )!,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Container(
                                        width: lerpDouble(46.0, 52.0, expandT)!,
                                        height:
                                            lerpDouble(46.0, 52.0, expandT)!,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: trailingBg,
                                        ),
                                        child: Center(
                                          child: (widget.isLoading ||
                                                  _isCheckingReg ||
                                                  _isLoadingTeam)
                                              ? SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: trailingIconColor,
                                                  ),
                                                )
                                              : AnimatedSwitcher(
                                                  duration: const Duration(
                                                    milliseconds: 220,
                                                  ),
                                                  transitionBuilder:
                                                      (child, anim) =>
                                                          ScaleTransition(
                                                    scale: anim,
                                                    child: child,
                                                  ),
                                                  child: Icon(
                                                    isReg
                                                        ? (_teamDetails != null
                                                            ? (_teamExpanded
                                                                ? Icons
                                                                    .keyboard_arrow_down_rounded
                                                                : Icons
                                                                    .keyboard_arrow_up_rounded)
                                                            : Icons.check_rounded)
                                                        : widget.isEnded
                                                            ? Icons
                                                                .event_busy_rounded
                                                            : widget
                                                                    .isRegistrationClosed
                                                                ? Icons
                                                                    .lock_outline_rounded
                                                                : !widget
                                                                        .needRegistration
                                                                    ? Icons
                                                                        .check_circle_outline_rounded
                                                                    : Icons
                                                                        .arrow_forward_rounded,
                                                    key: ValueKey(
                                                      'cta-icon-$_teamExpanded-$isReg-${widget.isEnded}-${widget.isRegistrationClosed}-${widget.needRegistration}-${_teamDetails != null}',
                                                    ),
                                                    color: trailingIconColor,
                                                    size: lerpDouble(
                                                      22.0,
                                                      24.0,
                                                      expandT,
                                                    )!,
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
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final heroHeight = screenH * 0.46;

    // Built ONCE per build(), never rebuilt on drag pixels!
    final heroPhoto = _buildHeroPhoto();
    final miniThumb = _buildMiniThumb(38);
    final metaStrip = _buildMetaStrip(context);
    final tabBodySwitcher = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: ExcelMotion.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (currentChild, previousChildren) {
        // Pin to topLeft so tabs of different heights never jump vertically
        // during crossfade/slide (AnimatedSwitcher defaults to Alignment.center).
        return Stack(
          alignment: Alignment.topLeft,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, anim) {
        final isIncoming =
            child.key == ValueKey('tab-${widget.selectedTabIndex}');
        final beginX = isIncoming ? _tabSlideDir * 0.08 : -_tabSlideDir * 0.08;
        return SlideTransition(
          position: Tween<Offset>(
            begin: Offset(beginX, 0),
            end: Offset.zero,
          ).animate(anim),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey('tab-${widget.selectedTabIndex}'),
        child: _buildTabBody(context),
      ),
    );
    final heroStatPills = _buildHeroStatPills();
    final sheet = _buildSheet(
      context,
      scheme,
      topPad,
      bottomPad,
      miniThumb,
      metaStrip,
      tabBodySwitcher,
    );
    final teamDrawer = _teamExpanded
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: _isLoadingTeam && _teamDetails == null
                ? _TeamDetailsSkeleton(accent: Colors.white)
                : _buildExpandedTeamDrawer(),
          )
        : const SizedBox.shrink();
    final cta = _buildCta(context, bottomPad, teamDrawer);

    return Listener(
      onPointerDown: (_) => _isPointerDown = true,
      onPointerUp: (_) {
        _isPointerDown = false;
        if (!_sheetController.isAttached) return;
        final s = _sheetController.size;
        if (!s.isFinite) return;
        if (s < 0.36) {
          _dismiss();
        } else if (s < 0.56) {
          _sheetController.animateTo(
            0.58,
            duration: const Duration(milliseconds: 260),
            curve: ExcelMotion.easeOut,
          );
        } else if (s < 0.98 && s != 0.58) {
          _sheetController.animateTo(
            s > 0.76 ? 1.0 : 0.58,
            duration: const Duration(milliseconds: 260),
            curve: ExcelMotion.easeOut,
          );
        }
      },
      onPointerCancel: (_) => _isPointerDown = false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Scrim + Hero Photo (isolated AnimatedBuilder, zero per-frame blur!)
          AnimatedBuilder(
            animation: _overlayListenable,
            child: heroPhoto,
            builder: (context, photo) {
              final riseT = _sheetRiseAnim.value;
              final extent = _sheetExtent.value;
              final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
              final pullDownT = ((0.58 - extent) / 0.34).clamp(0.0, 1.0);
              final dynamicHeroHeight = (screenH * (1.0 - extent) + 56).clamp(
                (heroHeight + 48).clamp(0.0, screenH),
                screenH,
              );
              final photoOpacity = (riseT *
                      (1.0 - expandT * 0.45) *
                      (1.0 - pullDownT * 0.90))
                  .clamp(0.0, 1.0);

              return Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    onTap: _dismiss,
                    child: ColoredBox(
                      color: Colors.black.withValues(
                        alpha: (0.68 * (extent / 0.58) * riseT)
                            .clamp(0.0, 0.68),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: dynamicHeroHeight,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: photoOpacity,
                        child: Transform.scale(
                          scale: 1.0 + expandT * 0.08 + pullDownT * 0.06,
                          child: photo,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // 2. Top Back + QR buttons + 2x3 Stat Pills (isolated from ListView!)
          AnimatedBuilder(
            animation: _overlayListenable,
            child: heroStatPills,
            builder: (context, pills) {
              final riseT = _sheetRiseAnim.value;
              final extent = _sheetExtent.value;
              final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
              final heroFade = (1.0 - expandT * 1.4).clamp(0.0, 1.0);
              final pullDownT = ((0.58 - extent) / 0.34).clamp(0.0, 1.0);
              final overlayAlpha =
                  (heroFade * riseT * (1.0 - pullDownT)).clamp(0.0, 1.0);

              if (overlayAlpha <= 0.02) return const SizedBox.shrink();

              final btnFill = isDark
                  ? const Color(0xFF26242E).withValues(alpha: 0.90)
                  : Colors.white.withValues(alpha: 0.90);

              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: ExcelSpacing.pageMargin,
                    top: topPad + 10,
                    child: Opacity(
                      opacity: overlayAlpha,
                      child: Material(
                        color: btnFill,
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
                  Positioned(
                    left: ExcelSpacing.pageMargin,
                    right: ExcelSpacing.pageMargin,
                    bottom: screenH * extent + 16,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: overlayAlpha,
                        child: pills,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // 3. Sheet: DraggableScrollableSheet is built ONCE per build();
          // AnimatedBuilder only morphs the top radius / entrance translation.
          AnimatedBuilder(
            animation: _overlayListenable,
            child: sheet,
            builder: (context, sheetChild) {
              final riseT = _sheetRiseAnim.value;
              final extent = _sheetExtent.value;
              final expandT = ((extent - 0.58) / 0.42).clamp(0.0, 1.0);
              final sheetRadius = lerpDouble(32.0, 0.0, expandT)!;
              final fullSheetTop = screenH * (1.0 - extent);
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
                        color: scheme.surface,
                        padding: const EdgeInsets.fromLTRB(
                          ExcelSpacing.pageMargin,
                          14,
                          ExcelSpacing.pageMargin,
                          0,
                        ),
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
                              widget.subtitle,
                              style: ExcelTypography.labelSm(
                                color: widget.accent,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              // The sheet's own ClipRRect handles the rounded top edge.
              return sheetChild!;
            },
          ),

          // 4. Chunky primary accent pill CTA (blur-free)
          cta,
        ],
      ),
    );
  }

  /// Three-line, text-only metadata summary revealed in the expanded/fullscreen
  /// sheet, where the 6 hero pills fade away.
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

    final displayFee =
        (widget.feeLabel.trim().isEmpty || widget.feeLabel == '₹0')
            ? 'Free'
            : widget.feeLabel;
    final hasPrize = widget.prizeLabel.trim().isNotEmpty &&
        widget.prizeLabel.toLowerCase() != 'free';
    final entries = <MapEntry<String, String>>[
      MapEntry('Date', widget.dateLabel),
      MapEntry('Time', widget.timeLabel),
      MapEntry('Venue', widget.venueLabel),
      if (hasPrize) MapEntry('Prize', widget.prizeLabel),
      MapEntry('Entry', displayFee),
      MapEntry('Team', widget.teamLabel),
    ];
    final rows = <Widget>[];
    for (var i = 0; i < entries.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 6));
      final left = entries[i];
      final right = i + 1 < entries.length ? entries[i + 1] : null;
      rows.add(
        Row(
          children: [
            item(left.key, left.value),
            const SizedBox(width: 10),
            if (right != null)
              item(right.key, right.value)
            else
              const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  Widget _buildTabBody(BuildContext context) {
    final scheme = context.excelColors;

    if (widget.selectedTabIndex == 1 || widget.selectedTabIndex == 2) {
      final isFormat = widget.selectedTabIndex == 1;
      final raw = isFormat ? widget.formatText : widget.rulesText;
      final lines = raw
          .split('\n')
          .map((l) => l.trim().replaceFirst(_bulletPrefixRe, ''))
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

      final widgets = <Widget>[];

      for (final line in items) {
        final isHeading = line.length <= 42 && _headingRe.hasMatch(line);
        if (isHeading) {
          if (widgets.isNotEmpty) {
            widgets.add(const SizedBox(height: 8));
          }
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                line.replaceFirst(_trailingPunctRe, ''),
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
        if (widget.eventStatus.isNotEmpty ||
            widget.day != null ||
            widget.numberOfRounds > 0 ||
            widget.referralPoints > 0 ||
            widget.needVolunteerForm) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.day != null)
                _metaChip(
                  scheme,
                  widget.accent,
                  widget.day == 0
                      ? 'Day 0 · Jan 15'
                      : 'Day ${widget.day} · Jan ${15 + widget.day!}',
                ),
              if (widget.eventStatus.isNotEmpty)
                _metaChip(
                  scheme,
                  widget.accent,
                  widget.eventStatus
                      .replaceAll('_', ' ')
                      .split(RegExp(r'\s+'))
                      .map((w) => w.isEmpty
                          ? w
                          : '${w[0].toUpperCase()}${w.substring(1)}')
                      .join(' '),
                ),
              if (widget.numberOfRounds > 0)
                _metaChip(
                  scheme,
                  widget.accent,
                  widget.currentRound != null && widget.currentRound! > 0
                      ? 'Round ${widget.currentRound}/${widget.numberOfRounds}'
                      : '${widget.numberOfRounds} Rounds',
                ),
              if (widget.referralPoints > 0)
                _metaChip(
                  scheme,
                  widget.accent,
                  '${widget.referralPoints} Referral pts',
                ),
              if (widget.needVolunteerForm)
                _metaChip(scheme, widget.accent, 'Volunteer Form'),
            ],
          ),
        ],
        if (widget.rounds.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Rounds',
            style: ExcelTypography.flex(
              fontSize: 15,
              wght: 800,
              wdth: 102,
              rond: 60,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.rounds.map((r) {
            final label = (r.round ?? '').trim().isNotEmpty
                ? r.round!.trim()
                : 'Round ${r.id}';
            final dayText = r.day != null ? 'Day ${r.day}' : '';
            final dtText = r.datetime != null
                ? DateFormat('MMM d, h:mm a').format(r.datetime!.toLocal())
                : '';
            final sub = [dayText, dtText].where((s) => s.isNotEmpty).join(' · ');
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: widget.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sub.isNotEmpty ? '$label — $sub' : label,
                      style: ExcelTypography.bodySm(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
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

  Widget _metaChip(ColorScheme scheme, Color accent, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: ExcelRadius.pill,
        border: Border.all(
          color: accent.withValues(alpha: 0.22),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: ExcelTypography.labelSm(color: accent).copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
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

import 'dart:ui';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/discover/widgets/discover_card.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_bloc.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_event.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_state.dart';
import 'package:excelapp2025/features/event_detail/data/models/event_detail_model.dart';
import 'package:excelapp2025/features/event_detail/data/repository/event_detail_repo.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/view/create_acc_screen.dart';
import 'package:excelapp2025/features/profile/view/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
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

    return Scaffold(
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
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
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
              subtitle: '$category  •  Excel 2026',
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
              teamLabel: isTeam ? 'Team' : 'Solo',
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
              isLoading: isLoading,
              onRegister: () {
                if (loadedEvent != null && regLink.isNotEmpty) {
                  _launchRegistrationLink(context, regLink);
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
    final uri = Uri.tryParse(url);
    if (uri == null) return;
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
  bool _isPointerDown = false;
  bool _isSweepingRegister = false;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onExtentChanged);
    _registerSweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  void _onExtentChanged() {
    if (!mounted || _isDismissing) return;
    final extent = _sheetController.size;
    if ((extent - _sheetExtent).abs() > 0.005) {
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

  Future<void> _onRegisterTap() async {
    if (widget.isLoading || _isSweepingRegister) return;
    setState(() => _isSweepingRegister = true);
    try {
      await _registerSweepController.forward(from: 0.0);
    } finally {
      if (mounted) {
        _registerSweepController.reset();
        setState(() => _isSweepingRegister = false);
      }
    }
    if (mounted) widget.onRegister();
  }

  void _onHandleDragUpdate(DragUpdateDetails details, double screenH) {
    if (!_sheetController.isAttached) return;
    final next = (_sheetController.size - details.delta.dy / screenH)
        .clamp(0.0, 0.94);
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
        0.94,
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
                color: widget.accent.withValues(alpha: 0.16),
                child: Icon(Icons.event_rounded, color: widget.accent, size: 18),
              );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;

    // Sheet extent 0.58 (resting below hero) -> 0.94 (expanded full sheet)
    final expandT = ((_sheetExtent - 0.58) / (0.94 - 0.58)).clamp(0.0, 1.0);
    final heroFade = (1.0 - expandT * 1.4).clamp(0.0, 1.0);
    final compactHeaderT = ((expandT - 0.55) / 0.45).clamp(0.0, 1.0);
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
          } else if (s >= 0.56 && s < 0.92 && s != 0.58) {
            _sheetController.animateTo(
              s > 0.74 ? 0.94 : 0.58,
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

          final heroPhoto = Stack(
            fit: StackFit.expand,
            children: [
              if (widget.icon.startsWith('assets/'))
                Image.asset(
                  widget.icon,
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                )
              else if (widget.icon.isNotEmpty)
                CachedImage(
                  imageUrl: widget.icon,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  borderRadius: BorderRadius.zero,
                )
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [widget.accent, const Color(0xFF1A1020)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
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
                color: Colors.white.withValues(alpha: 0.88),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _dismiss,
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: Color(0xFF1C1B22),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // 2x3 grid of accent-tinted frosted stat pills floating over the hero photo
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
          maxChildSize: 0.94,
          snap: true,
          snapSizes: const [0.58, 0.94],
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
                            if (compactHeaderT > 0.02)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  ExcelSpacing.pageMargin,
                                  10,
                                  ExcelSpacing.pageMargin,
                                  4,
                                ),
                                child: Opacity(
                                  opacity: compactHeaderT,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildMiniThumb(34),
                                      IconButton(
                                        icon: Icon(
                                          Icons.close_rounded,
                                          color: scheme.onSurfaceVariant,
                                          size: 22,
                                        ),
                                        onPressed: _dismiss,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 10),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            ExcelSpacing.pageMargin,
                            compactHeaderT > 0.3 ? 6 : 16,
                            ExcelSpacing.pageMargin,
                            bottomPad + 96,
                          ),
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                              behavior: HitTestBehavior.translucent,
                              onHorizontalDragEnd: (details) {
                                final vx = details.primaryVelocity ?? 0.0;
                                if (vx < -280 && widget.selectedTabIndex < 3) {
                                  widget.onTabSelected(
                                    widget.selectedTabIndex + 1,
                                  );
                                } else if (vx > 280 &&
                                    widget.selectedTabIndex > 0) {
                                  widget.onTabSelected(
                                    widget.selectedTabIndex - 1,
                                  );
                                }
                              },
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                                child: KeyedSubtree(
                                  key: ValueKey('tab-${widget.selectedTabIndex}'),
                                  child: _buildTabBody(context),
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
                  borderRadius: ExcelRadius.pill,
                  child: Material(
                    color: widget.accent,
                    borderRadius: ExcelRadius.pill,
                    elevation: 0,
                    child: InkWell(
                      borderRadius: ExcelRadius.pill,
                      onTap: widget.isLoading ? null : _onRegisterTap,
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
                              widget.isRegistered
                                  ? 'REGISTERED'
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
                              '${widget.feeLabel == '₹0' ? 'Entry Free' : 'Fee ${widget.feeLabel}'}  •  ${widget.prizeLabel} Pool',
                              style: ExcelTypography.labelSm(
                                color: Colors.white.withValues(alpha: 0.88),
                              ).copyWith(
                                fontSize: lerpDouble(11.5, 12.5, expandT)!,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: lerpDouble(46.0, 52.0, expandT)!,
                        height: lerpDouble(46.0, 52.0, expandT)!,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: Center(
                          child: widget.isLoading
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: widget.accent,
                                  ),
                                )
                              : Icon(
                                  Icons.arrow_forward_rounded,
                                  color: widget.accent,
                                  size: lerpDouble(22.0, 24.0, expandT)!,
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
      int stepNum = 0;

      for (final line in items) {
        final isHeading = line.length <= 42 && headingRegex.hasMatch(line);
        if (isHeading) {
          stepNum = 0;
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
          stepNum++;
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.accent.withValues(alpha: 0.14),
                    ),
                    child: Center(
                      child: Text(
                        '$stepNum',
                        style: ExcelTypography.labelSm(color: widget.accent)
                            .copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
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

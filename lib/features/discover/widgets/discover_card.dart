import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/marquee_text.dart';
import 'package:excelapp2025/core/widgets/strict_horizontal_drag.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Maps each event type/category to its own Multiverse primary accent color.
Color eventAccentColor(EventModel event) {
  final type = event.eventType.toLowerCase();
  final cat = event.category.toLowerCase();
  if (type.contains('competition') || cat.contains('cs-tech')) {
    return const Color(0xFFB50B56); // Magenta
  }
  if (cat.contains('workshop') || type.contains('workshop')) {
    return const Color(0xFF006978); // Teal
  }
  if (cat.contains('talk') || type.contains('talk')) {
    return const Color(0xFF5B35B5); // Violet
  }
  if (cat.contains('proshow') || type.contains('proshow')) {
    return const Color(0xFFC8430E); // Coral
  }
  return const Color(0xFFC8430E); // Coral (General / default)
}

/// Formats backend category keys like `cs_tech`, `gen_tech`, `non_tech`
/// into clean display labels (`CS TECH`, `GEN TECH`, `NON TECH`).
String formatEventCategory(String raw) {
  final cleaned = raw.trim().replaceAll('_', ' ').replaceAll('-', ' ');
  if (cleaned.isEmpty) return 'Event';
  return cleaned.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
}

String eventDisplayBadge(EventModel event) {
  final type = event.eventType.toLowerCase();
  final cat = event.category.trim();
  if (type.contains('competition')) return 'Competition';
  if (cat.isNotEmpty) return formatEventCategory(cat);
  if (event.eventType.isNotEmpty) {
    return formatEventCategory(event.eventType);
  }
  return 'Event';
}

/// Fast 120fps compact frosted event card with concentric corners (`28 - 12 = 16`):
/// - Keeps the clean compact card layout (thumbnail, category pill, chunky title,
///   description, bottom metadata + `Register` pill, top-right **Heart** button).
/// - Zero per-card `BackdropFilter` so scrolling stays silky-smooth at 120fps while
///   still letting the shared Multiverse ambient background tint softly through.
/// - Swipe LEFT  -> reveals the solid accent `→ Register` stub from the mockup.
/// - Swipe RIGHT -> reveals `♥ Like` with haptic feedback and toggles favorite.
class DiscoverCard extends StatefulWidget {
  final EventModel event;
  final VoidCallback? onTapOverride;

  const DiscoverCard({
    super.key,
    required this.event,
    this.onTapOverride,
  });

  @override
  State<DiscoverCard> createState() => _DiscoverCardState();
}

class _DiscoverCardState extends State<DiscoverCard>
    with TickerProviderStateMixin {
  final GlobalKey _cardKey = GlobalKey();
  late final AnimationController _snapController;
  late final AnimationController _heartBloomController;
  double _dragX = 0.0;
  double _snapStart = 0.0;
  bool _triggeredHaptic = false;
  bool _isBlooming = false;
  bool _isUnlikeAnim = false;
  int _bloomToken = 0;

  static const double _maxDrag = 114.0;
  static const double _triggerThreshold = 92.0; // firmer threshold cuts mis-swipes
  static const double _outerRadius = 28.0; // concentric with 12px pad + 16px thumb

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    )
      ..addListener(() {
        final t =
            const Cubic(0.16, 1.0, 0.3, 1.0).transform(_snapController.value);
        final next = _snapStart * (1.0 - t);
        if (next != _dragX) {
          setState(() => _dragX = next);
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            !_isBlooming &&
            _dragX != 0.0 &&
            mounted) {
          setState(() => _dragX = 0.0);
        }
      });
    _heartBloomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _snapController.dispose();
    _heartBloomController.dispose();
    super.dispose();
  }

  void _openDetail() {
    if (widget.onTapOverride != null) {
      widget.onTapOverride!();
      return;
    }
    Rect? originRect;
    final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      originRect = box.localToGlobal(Offset.zero) & box.size;
    }

    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: widget.event.id,
          previewEvent: widget.event,
          routeAnimation: animation,
          originRect: originRect,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  void _onHorizontalDragStart(DragStartDetails details) {}

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    // Cancel any active snap/bloom so the card never fights the user's finger
    if (_snapController.isAnimating ||
        _heartBloomController.isAnimating ||
        _isBlooming) {
      _bloomToken++;
      _snapController.stop();
      _heartBloomController.stop();
      _snapController.reset();
      _heartBloomController.reset();
      _isBlooming = false;
    }

    // Pure 1:1 tracking (Flutter's native kTouchSlop handles axis lock cleanly with zero jitter!)
    final next = (_dragX + details.delta.dx).clamp(-_maxDrag, _maxDrag);

    if (next.abs() >= _triggerThreshold && !_triggeredHaptic) {
      _triggeredHaptic = true;
      HapticFeedback.lightImpact();
    } else if (next.abs() < _triggerThreshold) {
      _triggeredHaptic = false;
    }
    setState(() => _dragX = next);
  }

  void _onHorizontalDragCancel() {
    _triggeredHaptic = false;
    if (_dragX != 0.0) {
      _snapStart = _dragX;
      _snapController.duration = const Duration(milliseconds: 280);
      _snapController.forward(from: 0.0);
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _triggeredHaptic = false;
    final vx = details.primaryVelocity ?? 0.0;

    // Reversed swipe directions:
    // - Swipe LEFT  -> Like / Unlike (bloom on like, shrink-out on unlike)
    // - Swipe RIGHT -> Open / Register event detail
    final didSwipeLeft =
        _dragX <= -_triggerThreshold || (_dragX < -58 && vx < -820);
    final didSwipeRight =
        _dragX >= _triggerThreshold || (_dragX > 58 && vx > 820);

    if (didSwipeLeft && vx <= 200) {
      HapticFeedback.mediumImpact();
      final favBloc = context.read<FavoritesBloc>();
      final wasFav = favBloc.state.isFavorite(widget.event.id);
      favBloc.add(ToggleFavoriteEvent(widget.event.id));

      final token = ++_bloomToken;
      _snapStart = _dragX;
      _snapController.reset();
      _heartBloomController.reset();
      setState(() {
        _isBlooming = true;
        _isUnlikeAnim = wasFav;
      });
      _runLikeBloom(token);
      return;
    }

    if (didSwipeRight && vx >= -200) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _openDetail();
      });
    }

    _snapStart = _dragX;
    _snapController.duration = const Duration(milliseconds: 300);
    _snapController.forward(from: 0.0);
  }

  Future<void> _runLikeBloom(int token) async {
    try {
      await _heartBloomController.forward(from: 0.0);
      if (!mounted || token != _bloomToken) return;
      _snapController.duration = Duration(
        milliseconds: _isUnlikeAnim ? 420 : 680,
      );
      await _snapController.forward(from: 0.0);
      if (!mounted || token != _bloomToken) return;
      _heartBloomController.reset();
      _snapController.reset();
      setState(() {
        _isBlooming = false;
        _isUnlikeAnim = false;
        _dragX = 0.0;
      });
    } catch (_) {
      // Cancelled cleanly by a new drag
    }
  }

  static const List<String> _debugMultiverseArt = [
    'assets/images/event_art_magenta.jpg',
    'assets/images/event_art_teal.jpg',
    'assets/images/event_art_coral.jpg',
    'assets/images/event_art_violet.jpg',
    'assets/images/event_art_emerald.jpg',
  ];

  Widget _buildThumb(Color accent) {
    const double size = 66.0;
    const double innerRadius = 16.0; // concentric: 28 outer - 12 padding = 16
    final icon = kDebugMode
        ? _debugMultiverseArt[widget.event.id.abs() % _debugMultiverseArt.length]
        : widget.event.icon;
    final child = icon.startsWith('assets/')
        ? Image.asset(
            icon,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: 180,
            gaplessPlayback: true,
          )
        : icon.isNotEmpty
            ? CachedImage(
                key: ValueKey('${widget.event.id}-$icon'),
                imageUrl: icon,
                width: size,
                height: size,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.circular(innerRadius),
              )
            : Container(
                width: size,
                height: size,
                color: Colors.black,
                child: const Icon(
                  Icons.event_rounded,
                  color: Colors.white54,
                  size: 28,
                ),
              );

    return ClipRRect(
      borderRadius: BorderRadius.circular(innerRadius),
      child: ColoredBox(
        color: Colors.black,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final accent = eventAccentColor(widget.event);
    final badge = eventDisplayBadge(widget.event);
    final dateStr = DateFormat('MMM dd').format(widget.event.datetime.toLocal());
    final venueShort = widget.event.venue.split(',').first.trim();
    final prizeText =
        (widget.event.prizeMoney != null && widget.event.prizeMoney! > 0)
            ? '₹${NumberFormat('#,##,###').format(widget.event.prizeMoney)}'
            : 'Free';

    final likeReveal = (-_dragX / _triggerThreshold).clamp(0.0, 1.0);
    final regReveal = (_dragX / _triggerThreshold).clamp(0.0, 1.0);

    final bool needsClip = _dragX != 0.0 || _isBlooming;
    final Widget cardStack = Stack(
          children: [
            // Swipe-LEFT reveal: Like (bloom) / Unlike (shrink-out to tiny!)
            // Only rendered when drag is clearly visible (> 1.5px) so no icon leaks at rest!
            if (_dragX < -1.5 || _isBlooming)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _heartBloomController,
                    _snapController,
                  ]),
                  builder: (context, _) {
                    final rawBloom = const Cubic(0.65, 0.0, 0.85, 0.25)
                        .transform(_heartBloomController.value);
                    final fadeProgress =
                        (_snapController.value / 0.72).clamp(0.0, 1.0);
                    final double heartScale;
                    final double heartOpacity;
                    final Color baseColor;

                    if (_isUnlikeAnim) {
                      // Distinct unlike: shrinks cleanly from normal size down to tiny!
                      heartScale = (1.15 - rawBloom * 1.02).clamp(0.10, 1.15);
                      heartOpacity = (1.0 - rawBloom * 0.90) *
                          (1.0 - Curves.easeOut.transform(fadeProgress));
                      baseColor = const Color(0xFF475569);
                    } else {
                      heartScale =
                          (0.85 + likeReveal * 0.40) + rawBloom * 48.0;
                      heartOpacity = _isBlooming
                          ? (1.0 - Curves.easeOutCubic.transform(fadeProgress))
                              .clamp(0.0, 1.0)
                          : 1.0;
                      baseColor = const Color(0xFFE11D48);
                    }

                    final bgAlpha = _isBlooming
                        ? ((_isUnlikeAnim ? 0.80 : 0.96) *
                                (1.0 -
                                    Curves.easeOut
                                        .transform(_snapController.value)))
                            .clamp(0.0, 0.96)
                        : (0.28 + likeReveal * 0.68);
                    final labelOpacity =
                        (1.0 - rawBloom * 2.4).clamp(0.0, 1.0);

                    return Container(
                      alignment: Alignment.centerRight,
                      color: baseColor.withValues(alpha: bgAlpha),
                      child: SizedBox(
                        width: (-_dragX).clamp(68.0, 112.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Opacity(
                              opacity: heartOpacity.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: heartScale,
                                child: Icon(
                                  _isUnlikeAnim
                                      ? Icons.heart_broken_rounded
                                      : Icons.favorite_rounded,
                                  color: (likeReveal > 0.45 || _isBlooming)
                                      ? Colors.white
                                      : baseColor,
                                  size: 28,
                                ),
                              ),
                            ),
                            if (labelOpacity > 0.02) ...[
                              const SizedBox(height: 2),
                              Opacity(
                                opacity: labelOpacity,
                                child: Text(
                                  _isUnlikeAnim ? 'Removed' : 'Like',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.visible,
                                  style: ExcelTypography.labelSm(
                                    color: likeReveal > 0.45
                                        ? Colors.white
                                        : baseColor,
                                  ).copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Swipe-RIGHT reveal: Solid accent `→ Register`
            if (_dragX > 1.5 && !_isBlooming)
              Positioned.fill(
                child: Container(
                  padding: const EdgeInsets.only(left: 22),
                  alignment: Alignment.centerLeft,
                  color: accent.withValues(alpha: 0.85 + regReveal * 0.15),
                  child: Transform.scale(
                    scale: 0.76 +
                        regReveal * 0.28 +
                        (_dragX >= _triggerThreshold ? 0.14 : 0.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Register',
                          style: ExcelTypography.labelSm(
                            color: Colors.white,
                          ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Foreground compact card (zero BackdropFilter = locked 120fps scrolling)
            Transform.translate(
              offset: Offset(_dragX, 0),
              child: RepaintBoundary(
                child: CardSwipeGestureDetector(
                  key: _cardKey,
                  onHorizontalDragStart: _onHorizontalDragStart,
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  onHorizontalDragCancel: _onHorizontalDragCancel,
                  onTap: _openDetail,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_outerRadius),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: Theme.of(context).brightness == Brightness.dark
                            ? [
                                Color.lerp(
                                  const Color(0xFF282336),
                                  accent,
                                  0.18,
                                )!
                                    .withValues(alpha: 0.72),
                                const Color(0xFF1A1725).withValues(alpha: 0.80),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.92),
                                Color.lerp(Colors.white, accent, 0.06)!
                                    .withValues(alpha: 0.82),
                              ],
                      ),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.14)
                            : accent.withValues(alpha: 0.14),
                        width: 0.9,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1F1228)
                              .withValues(alpha: 0.07),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildThumb(accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: ExcelRadius.pill,
                                    ),
                                    child: Text(
                                      badge,
                                      style: ExcelTypography.labelSm(
                                        color: accent,
                                      ).copyWith(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  MarqueeText(
                                    text: widget.event.name,
                                    style: ExcelTypography.flex(
                                      fontSize: 19,
                                      wght: 900,
                                      wdth: 112,
                                      rond: 100,
                                      slnt: -6,
                                      letterSpacing: -0.6,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  MarqueeText(
                                    text: widget.event.about,
                                    style: ExcelTypography.bodySm(
                                      color: scheme.onSurfaceVariant,
                                    ).copyWith(fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Heart / Like button (replaces bookmark)
                            BlocSelector<FavoritesBloc, FavoritesState, bool>(
                              selector: (s) => s.isFavorite(widget.event.id),
                              builder: (context, isFav) {
                                return Material(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white.withValues(alpha: 0.10)
                                      : Colors.white.withValues(alpha: 0.72),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () =>
                                        context.read<FavoritesBloc>().add(
                                              ToggleFavoriteEvent(
                                                widget.event.id,
                                              ),
                                            ),
                                    child: SizedBox(
                                      width: 34,
                                      height: 34,
                                      child: Center(
                                        child: Icon(
                                          isFav
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          size: 18,
                                          color: isFav
                                              ? const Color(0xFFE11D48)
                                              : accent,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: MarqueeText.rich(
                                style: ExcelTypography.labelSm(
                                  color: scheme.onSurfaceVariant,
                                  tabularNums: true,
                                ).copyWith(fontSize: 12),
                                textSpan: TextSpan(
                                  style: ExcelTypography.labelSm(
                                    color: scheme.onSurfaceVariant,
                                    tabularNums: true,
                                  ).copyWith(fontSize: 12),
                                  children: [
                                    TextSpan(
                                      text: '$dateStr  ·  $venueShort  ·  ',
                                    ),
                                    TextSpan(
                                      text: prizeText,
                                      style: TextStyle(
                                        color: accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            BlocSelector<ProfileBloc, ProfileState, bool>(
                              selector: (s) =>
                                  s is ProfileLoaded &&
                                  s.profileModel.registeredEvents
                                      .any((e) => e.id == widget.event.id),
                              builder: (context, isReg) {
                                if (isReg) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF16A34A)
                                          .withValues(alpha: 0.14),
                                      borderRadius: ExcelRadius.pill,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: Color(0xFF16A34A),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Registered',
                                          style: ExcelTypography.labelSm(
                                            color: const Color(0xFF16A34A),
                                          ).copyWith(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: ExcelRadius.pill,
                                  ),
                                  child: Text(
                                    'Register',
                                    style: ExcelTypography.labelSm(
                                      color: Colors.white,
                                    ).copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: needsClip
            ? ClipRRect(
                borderRadius: BorderRadius.circular(_outerRadius),
                child: cardStack,
              )
            : cardStack,
      ),
    );
  }
}

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/favorites/favorites_state.dart';
import 'package:excelapp2025/core/services/event_logo_service.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/marquee_text.dart';
import 'package:excelapp2025/core/widgets/strict_horizontal_drag.dart';
import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// 120Hz-optimized Schedule timeline row with fixed `itemExtent = 82.0`.
class CalendarCard extends StatefulWidget {
  static const double itemExtent = 82.0;

  final CalendarEventModel event;
  final Color accent;
  final bool showLineBelow;

  const CalendarCard({
    super.key,
    required this.event,
    required this.accent,
    this.showLineBelow = true,
  });

  @override
  State<CalendarCard> createState() => _CalendarCardState();
}

class _CalendarCardState extends State<CalendarCard>
    with TickerProviderStateMixin {
  static final DateFormat _timeFmt = DateFormat('hh:mm');
  static final DateFormat _periodFmt = DateFormat('a');

  static const double _maxDrag = 114.0;
  static const double _triggerThreshold = 92.0;

  final ValueNotifier<double> _dragX = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _swipeActive = ValueNotifier<bool>(false);

  AnimationController? _snapController;
  AnimationController? _heartBloomController;

  double _snapStart = 0.0;
  bool _triggeredHaptic = false;
  bool _isBlooming = false;
  bool _isUnlikeAnim = false;
  int _bloomToken = 0;

  AnimationController _ensureSnapController() {
    return _snapController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )
      ..addListener(() {
        final t = const Cubic(0.16, 1.0, 0.3, 1.0)
            .transform(_snapController!.value);
        _dragX.value = _snapStart * (1.0 - t);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_isBlooming && mounted) {
          _dragX.value = 0.0;
          _swipeActive.value = false;
        }
      });
  }

  AnimationController _ensureBloomController() {
    return _heartBloomController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _dragX.dispose();
    _swipeActive.dispose();
    _snapController?.dispose();
    _heartBloomController?.dispose();
    super.dispose();
  }

  void _openDetail() {
    final event = widget.event;
    final preview = EventModel(
      id: event.id,
      name: event.name,
      icon: event.icon,
      eventType: 'Event',
      category: '',
      about: '',
      datetime: event.datetime,
      venue: event.venue,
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
          eventId: event.id,
          previewEvent: preview,
          routeAnimation: animation,
        ),
        transitionsBuilder: (_, __, ___, child) => child,
      ),
    );
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_snapController?.isAnimating == true ||
        _heartBloomController?.isAnimating == true ||
        _isBlooming) {
      _bloomToken++;
      _snapController?.stop();
      _heartBloomController?.stop();
      _snapController?.reset();
      _heartBloomController?.reset();
      _isBlooming = false;
    }

    final next = (_dragX.value + details.delta.dx).clamp(-_maxDrag, _maxDrag);
    if (next.abs() >= _triggerThreshold && !_triggeredHaptic) {
      _triggeredHaptic = true;
      HapticFeedback.lightImpact();
    } else if (next.abs() < _triggerThreshold) {
      _triggeredHaptic = false;
    }

    // Show the heart-broken ("Removed") reveal *while* swiping an already
    // liked item, not only after the drop commits the unfavorite.
    if (next < -1.5) {
      _isUnlikeAnim =
          context.read<FavoritesBloc>().state.isFavorite(widget.event.id);
    } else if (next > 1.5) {
      _isUnlikeAnim = false;
    }

    if (!_swipeActive.value && next.abs() > 0.5) {
      _swipeActive.value = true;
    }
    _dragX.value = next;
  }

  void _onHorizontalDragCancel() {
    _triggeredHaptic = false;
    if (_dragX.value != 0.0) {
      _snapStart = _dragX.value;
      final snap = _ensureSnapController();
      snap.duration = const Duration(milliseconds: 280);
      snap.forward(from: 0.0);
    } else {
      _swipeActive.value = false;
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    _triggeredHaptic = false;
    final vx = details.primaryVelocity ?? 0.0;
    final dx = _dragX.value;

    final didSwipeLeft = dx <= -_triggerThreshold || (dx < -58 && vx < -820);
    final didSwipeRight = dx >= _triggerThreshold || (dx > 58 && vx > 820);

    if (didSwipeLeft && vx <= 200) {
      HapticFeedback.mediumImpact();
      final favBloc = context.read<FavoritesBloc>();
      final wasFav = favBloc.state.isFavorite(widget.event.id);
      favBloc.add(ToggleFavoriteEvent(widget.event.id));

      final token = ++_bloomToken;
      _snapStart = dx;
      final snap = _ensureSnapController()..reset();
      final bloom = _ensureBloomController()..reset();
      _isBlooming = true;
      _isUnlikeAnim = wasFav;
      _swipeActive.value = true;
      _runLikeBloom(token, snap, bloom);
      return;
    }

    if (didSwipeRight && vx >= -200) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _openDetail();
      });
    }

    _snapStart = dx;
    final snap = _ensureSnapController();
    snap.duration = const Duration(milliseconds: 300);
    snap.forward(from: 0.0);
  }

  Future<void> _runLikeBloom(
    int token,
    AnimationController snap,
    AnimationController bloom,
  ) async {
    try {
      await bloom.forward(from: 0.0);
      if (!mounted || token != _bloomToken) return;
      snap.duration = Duration(milliseconds: _isUnlikeAnim ? 420 : 680);
      await snap.forward(from: 0.0);
      if (!mounted || token != _bloomToken) return;
      bloom.reset();
      snap.reset();
      _isBlooming = false;
      _isUnlikeAnim = false;
      _dragX.value = 0.0;
      _swipeActive.value = false;
    } catch (_) {
      // Cancelled cleanly
    }
  }

  Widget _buildCircleThumb() {
    const double size = 50.0;
    final logoUrl = EventLogoService.resolveUrl(
      eventId: widget.event.id,
      eventName: widget.event.name,
    );

    final image = CachedImage(
      key: ValueKey('cal-${widget.event.id}-$logoUrl'),
      imageUrl: logoUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );

    return ClipOval(
      child: ColoredBox(color: Colors.black, child: image),
    );
  }

  Widget _buildSwipeRevealBody(Color accent) {
    final listenable = Listenable.merge([
      _dragX,
      if (_heartBloomController != null) _heartBloomController!,
      if (_snapController != null) _snapController!,
    ]);

    return ClipRRect(
      borderRadius: ExcelRadius.pill,
      child: AnimatedBuilder(
        animation: listenable,
        builder: (context, _) {
          final dx = _dragX.value;
          if (dx < -1.5 || _isBlooming) {
            final likeReveal = (-dx / _triggerThreshold).clamp(0.0, 1.0);
            final bloomVal = _heartBloomController?.value ?? 0.0;
            final snapVal = _snapController?.value ?? 0.0;
            final rawBloom =
                const Cubic(0.65, 0.0, 0.85, 0.25).transform(bloomVal);
            final fadeProgress = (snapVal / 0.72).clamp(0.0, 1.0);

            final double heartScale;
            final double heartOpacity;
            final Color baseColor;

            if (_isUnlikeAnim) {
              heartScale = (1.15 - rawBloom * 1.02).clamp(0.10, 1.15);
              heartOpacity = (1.0 - rawBloom * 0.90) *
                  (1.0 - Curves.easeOut.transform(fadeProgress));
              baseColor = const Color(0xFF475569);
            } else {
              heartScale = (0.85 + likeReveal * 0.40) + rawBloom * 42.0;
              heartOpacity = _isBlooming
                  ? (1.0 - Curves.easeOutCubic.transform(fadeProgress))
                      .clamp(0.0, 1.0)
                  : 1.0;
              baseColor = const Color(0xFFE11D48);
            }

            final bgAlpha = _isBlooming
                ? ((_isUnlikeAnim ? 0.80 : 0.96) *
                        (1.0 - Curves.easeOut.transform(snapVal)))
                    .clamp(0.0, 0.96)
                : (0.28 + likeReveal * 0.68);
            final labelOpacity = (1.0 - rawBloom * 2.4).clamp(0.0, 1.0);

            return Container(
              alignment: Alignment.centerRight,
              color: baseColor.withValues(alpha: bgAlpha),
              child: SizedBox(
                width: (-dx).clamp(64.0, 108.0),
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
                          size: 24,
                        ),
                      ),
                    ),
                    if (labelOpacity > 0.02) ...[
                      const SizedBox(height: 1),
                      Opacity(
                        opacity: labelOpacity,
                        child: Text(
                          _isUnlikeAnim ? 'Remove' : 'Like',
                          maxLines: 1,
                          softWrap: false,
                          style: ExcelTypography.labelSm(
                            color:
                                likeReveal > 0.45 ? Colors.white : baseColor,
                          ).copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          if (dx > 1.5) {
            final openReveal = (dx / _triggerThreshold).clamp(0.0, 1.0);
            return Container(
              padding: const EdgeInsets.only(left: 22),
              alignment: Alignment.centerLeft,
              color: accent.withValues(alpha: 0.85 + openReveal * 0.15),
              child: Transform.scale(
                scale: 0.78 + openReveal * 0.24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    Text(
                      'Open',
                      style: ExcelTypography.labelSm(color: Colors.white)
                          .copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final event = widget.event;
    final accent = widget.accent;
    final local = event.datetime.toLocal();
    final timeStr = _timeFmt.format(local);
    final periodStr = _periodFmt.format(local).toUpperCase();
    final venueShort = event.venue.split(',').first.trim();

    final pillBody = CardSwipeGestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: _onHorizontalDragCancel,
      onTap: _openDetail,
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 9, 11, 9),
        decoration: BoxDecoration(
          borderRadius: ExcelRadius.pill,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Color.lerp(const Color(0xFF282336), accent, 0.20)!
                        .withValues(alpha: 0.78),
                    const Color(0xFF1A1725).withValues(alpha: 0.86),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.94),
                    Color.lerp(Colors.white, accent, 0.08)!
                        .withValues(alpha: 0.86),
                  ],
          ),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : accent.withValues(alpha: 0.14),
            width: 0.9,
          ),
        ),
        child: Row(
          children: [
            _buildCircleThumb(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarqueeText(
                    text: event.name,
                    style: ExcelTypography.flex(
                      fontSize: 16,
                      wght: 860,
                      wdth: 104,
                      rond: 92,
                      slnt: -3,
                      letterSpacing: -0.3,
                      height: 1.08,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    venueShort.isEmpty ? 'Govt. MEC, Kochi' : venueShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ExcelTypography.labelSm(
                      color: scheme.onSurfaceVariant,
                    ).copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            BlocSelector<FavoritesBloc, FavoritesState, bool>(
              selector: (s) => s.isFavorite(event.id),
              builder: (context, isFav) {
                return Material(
                  color: isFav
                      ? const Color(0xFFE11D48).withValues(alpha: 0.14)
                      : accent.withValues(alpha: 0.10),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context
                          .read<FavoritesBloc>()
                          .add(ToggleFavoriteEvent(event.id));
                    },
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Center(
                        child: Icon(
                          isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 19,
                          color: isFav ? const Color(0xFFE11D48) : accent,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 70,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 48,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 14),
                  Text(
                    timeStr,
                    style: ExcelTypography.flex(
                      fontSize: 13.5,
                      wght: 820,
                      wdth: 96,
                      rond: 60,
                      color: scheme.onSurface,
                      tabularNums: true,
                    ).copyWith(height: 1.0),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    periodStr,
                    style: ExcelTypography.labelSm(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                    ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                  if (widget.showLineBelow) ...[
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        width: 1.4,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.24),
                          borderRadius: ExcelRadius.pill,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              // Constant tree shape: pillBody and its active gesture recognizer
              // stay in the same Stack slot for the whole gesture. Flipping
              // _swipeActive on the first 10-20px must NEVER relocate the body!
              child: ValueListenableBuilder<double>(
                valueListenable: _dragX,
                child: pillBody,
                builder: (context, dx, body) {
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _swipeActive,
                          builder: (context, active, _) {
                            if (!active) return const SizedBox.shrink();
                            return _buildSwipeRevealBody(accent);
                          },
                        ),
                      ),
                      Transform.translate(
                        key: const ValueKey('calendar-card-body'),
                        offset: Offset(dx, 0),
                        child: body,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

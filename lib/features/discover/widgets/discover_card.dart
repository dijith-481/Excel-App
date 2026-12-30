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
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Maps each event to the dominant accent color extracted from its artwork
/// (or its deterministic cosmic fallback icon).
Color eventAccentColor(EventModel event) {
  return EventLogoService.accentColor(
    eventId: event.id,
    eventName: event.name,
  );
}

final RegExp _multiSpaceRe = RegExp(r'\s+');

/// Formats backend category keys like `cs_tech`, `gen_tech`, `non_tech`
/// into clean display labels (`CS TECH`, `GEN TECH`, `NON TECH`).
String formatEventCategory(String raw) {
  final cleaned = raw.trim().replaceAll('_', ' ').replaceAll('-', ' ');
  if (cleaned.isEmpty) return 'Event';
  return cleaned.replaceAll(_multiSpaceRe, ' ').toUpperCase();
}

String eventDisplayBadge(EventModel event) {
  final type = event.eventType.toLowerCase();
  final cat = event.category.trim();
  if (type.contains('competition')) return 'Competition';
  if (cat.isNotEmpty) return formatEventCategory(cat);
  if (event.eventType.isNotEmpty) return formatEventCategory(event.eventType);
  return 'Event';
}

/// 120Hz-optimized compact event card:
/// - Zero `setState` during swipe/snap (driven by `ValueNotifier<double>`).
/// - Zero `AnimationController`s allocated until the user actually swipes.
/// - Static cached `DateFormat` / `NumberFormat` and single clip boundary.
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
  static final DateFormat _dateFmt = DateFormat('MMM dd');
  static final NumberFormat _prizeFmt = NumberFormat('#,##,###');

  static const double _maxDrag = 114.0;
  static const double _triggerThreshold = 92.0;
  static const double _outerRadius = 28.0;
  static final BorderRadius _outerBorderRadius =
      BorderRadius.circular(_outerRadius);
  static final BorderRadius _thumbBorderRadius = BorderRadius.circular(16.0);

  // ValueNotifier keeps 120Hz drag/snap animations completely isolated from
  // the card body's build() method!
  final ValueNotifier<double> _dragX = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _swipeActive = ValueNotifier<bool>(false);

  // Lazily created ONLY when a horizontal swipe actually happens.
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
      duration: const Duration(milliseconds: 460),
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
    if (widget.onTapOverride != null) {
      widget.onTapOverride!();
      return;
    }

    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, animation, __) => EventDetailScreen(
          eventId: widget.event.id,
          previewEvent: widget.event,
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
      // Cancelled cleanly by a new drag
    }
  }

  Widget _buildThumb() {
    const double size = 66.0;
    final logoUrl = EventLogoService.resolveUrl(
      eventId: widget.event.id,
      eventName: widget.event.name,
    );

    // Single clip boundary on parent ClipRRect (no borderRadius passed inside!)
    final image = CachedImage(
      key: ValueKey('${widget.event.id}-$logoUrl'),
      imageUrl: logoUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );

    return ClipRRect(
      borderRadius: _thumbBorderRadius,
      child: ColoredBox(color: Colors.black, child: image),
    );
  }

  Widget _buildCardBody(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final event = widget.event;
    final accent = eventAccentColor(event);
    final badge = eventDisplayBadge(event);
    final dateStr = _dateFmt.format(event.datetime.toLocal());
    final venueShort = event.venue.split(',').first.trim();
    final prizeText = (event.prizeMoney != null && event.prizeMoney! > 0)
        ? '₹${_prizeFmt.format(event.prizeMoney)}'
        : 'Free';

    return CardSwipeGestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: _onHorizontalDragCancel,
      onTap: _openDetail,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: _outerBorderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Color.lerp(const Color(0xFF282336), accent, 0.18)!
                        .withValues(alpha: 0.78),
                    const Color(0xFF1A1725).withValues(alpha: 0.86),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.94),
                    Color.lerp(Colors.white, accent, 0.06)!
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildThumb(),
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ExcelTypography.labelSm(color: accent)
                              .copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      MarqueeText(
                        text: event.name,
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
                      Text(
                        event.about,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ExcelTypography.bodySm(
                          color: scheme.onSurfaceVariant,
                        ).copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                BlocSelector<FavoritesBloc, FavoritesState, bool>(
                  selector: (s) => s.isFavorite(event.id),
                  builder: (context, isFav) {
                    return Material(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white.withValues(alpha: 0.72),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context
                            .read<FavoritesBloc>()
                            .add(ToggleFavoriteEvent(event.id)),
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Center(
                            child: Icon(
                              isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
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
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: ExcelTypography.labelSm(
                        color: scheme.onSurfaceVariant,
                        tabularNums: true,
                      ).copyWith(fontSize: 12),
                      children: [
                        TextSpan(text: '$dateStr  ·  $venueShort  ·  '),
                        TextSpan(
                          text: prizeText,
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                BlocSelector<ProfileBloc, ProfileState, bool>(
                  selector: (s) =>
                      s is ProfileLoaded &&
                      s.profileModel.registeredEvents
                          .any((e) => e.id == event.id),
                  builder: (context, isReg) {
                    if (isReg) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A).withValues(alpha: 0.14),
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
                        style: ExcelTypography.labelSm(color: Colors.white)
                            .copyWith(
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
    );
  }

  Widget _buildSwipeRevealBody(Color accent) {
    final animListenable = Listenable.merge([
      _dragX,
      if (_heartBloomController != null) _heartBloomController!,
      if (_snapController != null) _snapController!,
    ]);

    return ClipRRect(
      borderRadius: _outerBorderRadius,
      child: AnimatedBuilder(
        animation: animListenable,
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
              heartScale = (0.85 + likeReveal * 0.40) + rawBloom * 48.0;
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
                width: (-dx).clamp(68.0, 112.0),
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
                          _isUnlikeAnim ? 'Remove' : 'Like',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: ExcelTypography.labelSm(
                            color:
                                likeReveal > 0.45 ? Colors.white : baseColor,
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
          }

          if (dx > 1.5) {
            final regReveal = (dx / _triggerThreshold).clamp(0.0, 1.0);
            return Container(
              padding: const EdgeInsets.only(left: 22),
              alignment: Alignment.centerLeft,
              color: accent.withValues(alpha: 0.85 + regReveal * 0.15),
              child: Transform.scale(
                scale: 0.76 +
                    regReveal * 0.28 +
                    (dx >= _triggerThreshold ? 0.14 : 0.0),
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
                      style: ExcelTypography.labelSm(color: Colors.white)
                          .copyWith(
                        fontSize: 11.5,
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
    final accent = eventAccentColor(widget.event);

    // Constant tree shape: the card body (and its active gesture recognizer)
    // stays in the exact same Stack slot for the whole gesture. Flipping
    // _swipeActive on the first 10-20px must NEVER move the body to a new
    // parent, otherwise the in-flight drag recognizer is disposed mid-swipe!
    // Pure Translate transforms with dx == 0 short-circuit to no layer.
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ValueListenableBuilder<double>(
        valueListenable: _dragX,
        child: _buildCardBody(context),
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
                key: const ValueKey('discover-card-body'),
                offset: Offset(dx, 0),
                child: body,
              ),
            ],
          );
        },
      ),
    );
  }
}

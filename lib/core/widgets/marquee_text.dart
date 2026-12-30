import 'dart:async';

import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:flutter/material.dart';

/// Zero-overhead single-line marquee tuned for 120Hz scrolling lists:
/// - Disposes [TextPainter] immediately (fixes native paragraph memory leak).
/// - Allocates **0 tickers / 0 controllers** whenever text fits (majority of rows).
/// - Uses GPU-only [Transform.translate] inside [ClipRect] — no nested
///   [SingleChildScrollView], no [ScrollController], no [AnimatedOpacity] saveLayer.
/// - Immediately pauses and snaps to 0 while the parent [Scrollable] is scrolling.
class MarqueeText extends StatefulWidget {
  final String? text;
  final InlineSpan? textSpan;
  final TextStyle style;
  final double pixelsPerSecond;
  final Duration startPause;
  final Duration endPause;

  const MarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.pixelsPerSecond = 22.0,
    this.startPause = const Duration(milliseconds: 2400),
    this.endPause = const Duration(milliseconds: 1800),
  }) : textSpan = null;

  const MarqueeText.rich({
    super.key,
    required this.textSpan,
    required this.style,
    this.pixelsPerSecond = 22.0,
    this.startPause = const Duration(milliseconds: 2400),
    this.endPause = const Duration(milliseconds: 1800),
  }) : text = null;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  ValueNotifier<bool>? _parentScrolling;
  Timer? _pauseTimer;
  int _runToken = 0;
  bool _running = false;

  double _lastMeasuredWidth = -1;
  String _lastMeasuredKey = '';
  double _overflowPx = 0.0;
  double _measuredHeight = 0.0;

  InlineSpan get _effectiveSpan =>
      widget.textSpan ?? TextSpan(text: widget.text ?? '', style: widget.style);

  String get _spanKey => widget.text ?? widget.textSpan?.toPlainText() ?? '';

  AnimationController _ensureController() {
    return _controller ??= AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextNotifier =
        Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (nextNotifier != _parentScrolling) {
      _parentScrolling?.removeListener(_onParentScrollChanged);
      _parentScrolling = nextNotifier;
      _parentScrolling?.addListener(_onParentScrollChanged);
    }
  }

  void _onParentScrollChanged() {
    if (!mounted) return;
    final scrolling = _parentScrolling?.value ?? false;
    if (scrolling) {
      _stopAndReset();
    } else if (_overflowPx > 2.0) {
      _startIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.textSpan != widget.textSpan ||
        oldWidget.pixelsPerSecond != widget.pixelsPerSecond) {
      _lastMeasuredKey = '';
      _stopAndReset();
    }
  }

  @override
  void dispose() {
    _parentScrolling?.removeListener(_onParentScrollChanged);
    _runToken++;
    _pauseTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _stopAndReset() {
    _runToken++;
    _pauseTimer?.cancel();
    _running = false;
    final ctrl = _controller;
    if (ctrl != null) {
      if (ctrl.isAnimating) ctrl.stop();
      if (ctrl.value != 0.0) ctrl.value = 0.0;
    }
  }

  void _startIfNeeded() {
    if (_running || !mounted || _overflowPx <= 2.0) return;
    if (_parentScrolling?.value ?? false) return;
    _running = true;
    _runLoop(_runToken);
  }

  Future<void> _sleep(Duration d, int token) async {
    final completer = Completer<void>();
    _pauseTimer?.cancel();
    _pauseTimer = Timer(d, () {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
    if (!mounted || token != _runToken) {
      throw const _MarqueeCancelled();
    }
  }

  Future<void> _runLoop(int token) async {
    try {
      final ctrl = _ensureController();
      while (mounted && token == _runToken) {
        await _sleep(widget.startPause, token);
        if (!mounted || token != _runToken) return;
        if ((_parentScrolling?.value ?? false) || _overflowPx <= 2.0) {
          _running = false;
          return;
        }

        final travelMs =
            (((_overflowPx + 14.0) / widget.pixelsPerSecond) * 1000)
                .round()
                .clamp(400, 30000);
        ctrl.duration = Duration(milliseconds: travelMs);
        await ctrl.forward(from: 0.0);
        if (!mounted || token != _runToken) return;

        await _sleep(widget.endPause, token);
        if (!mounted || token != _runToken) return;

        // Smooth quick glide back to start (zero saveLayer opacity pass!)
        ctrl.duration = const Duration(milliseconds: 420);
        await ctrl.reverse(from: 1.0);
      }
    } on _MarqueeCancelled {
      // Cancelled cleanly.
    } catch (_) {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final span = _effectiveSpan;
    final key = _spanKey;
    final textScaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);

    if (DevicePerfService.instance.isLite) {
      return Text.rich(
        span,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final rawMaxW = constraints.maxWidth;
        // Never let unbounded / NaN width constraints reach a SizedBox or
        // OverflowBox inside a card flex — that produces infinite RenderFlex
        // sizes and NaN offsets on some long-title cards.
        if (!rawMaxW.isFinite || rawMaxW <= 0) {
          return Text.rich(
            span,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }
        final maxW = rawMaxW;
        if (key != _lastMeasuredKey || (maxW - _lastMeasuredWidth).abs() > 1.0) {
          _lastMeasuredKey = key;
          _lastMeasuredWidth = maxW;
          final painter = TextPainter(
            text: span,
            maxLines: 1,
            textDirection: dir,
            textScaler: textScaler,
          )..layout(maxWidth: double.infinity);
          final textW = painter.width;
          final textH = painter.height;
          painter.dispose();
          _overflowPx = (textW.isFinite && textW > maxW + 1.0)
              ? (textW - maxW)
              : 0.0;
          _measuredHeight = (textH.isFinite && textH > 0) ? textH : 0.0;
        }

        if (_overflowPx <= 2.0 || _measuredHeight <= 0.0) {
          return Text.rich(
            span,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }

        final ctrl = _ensureController();
        if (!_running && !(_parentScrolling?.value ?? false)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _startIfNeeded();
          });
        }

        final travel = _overflowPx + 14.0;
        final childMaxW = _overflowPx + maxW + 16.0;
        final textChild = Text.rich(
          span,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
        );

        return ClipRect(
          child: SizedBox(
            width: maxW,
            height: _measuredHeight,
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: childMaxW.isFinite ? childMaxW : maxW,
              minHeight: 0,
              maxHeight: _measuredHeight,
              child: AnimatedBuilder(
                animation: ctrl,
                child: textChild,
                builder: (_, child) {
                  final dx = -travel * ctrl.value;
                  return Transform.translate(
                    offset: Offset(dx.isFinite ? dx : 0.0, 0.0),
                    child: child,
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

class _MarqueeCancelled implements Exception {
  const _MarqueeCancelled();
}

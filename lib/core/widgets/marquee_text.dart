import 'dart:async';

import 'package:flutter/material.dart';

/// High-performance single-line marquee designed for 60/120fps scrolling lists:
/// - **Zero `ShaderMask` / offscreen `saveLayer`** so mid/low-end Android devices
///   never drop frames while scrolling cards.
/// - Caches overflow measurement per `(text, maxWidth)` instead of laying out
///   a `TextPainter` on every build.
/// - Strictly constant `22 px/s` linear velocity (no upper duration clamp).
/// - Silently pauses and resets to `0` whenever the parent `Scrollable` scrolls.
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

class _MarqueeTextState extends State<MarqueeText> {
  final ScrollController _controller = ScrollController();
  ValueNotifier<bool>? _parentScrolling;
  Timer? _timer;
  int _runToken = 0;
  bool _running = false;
  double _opacity = 1.0;

  double _lastMeasuredWidth = -1;
  String _lastMeasuredKey = '';
  bool _cachedOverflows = false;

  InlineSpan get _effectiveSpan =>
      widget.textSpan ?? TextSpan(text: widget.text ?? '', style: widget.style);

  String get _spanKey => widget.text ?? widget.textSpan?.toPlainText() ?? '';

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
      final wasScrolled = _controller.hasClients && _controller.offset > 1.0;
      _runToken++;
      _timer?.cancel();
      _running = false;
      if (wasScrolled) {
        _controller.jumpTo(0.0);
        if (_opacity != 1.0) setState(() => _opacity = 1.0);
      }
    } else {
      if (_cachedOverflows) _startIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.textSpan != widget.textSpan ||
        oldWidget.pixelsPerSecond != widget.pixelsPerSecond) {
      _lastMeasuredKey = '';
      _restart();
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _lastMeasuredKey = '';
    _restart();
  }

  @override
  void dispose() {
    _parentScrolling?.removeListener(_onParentScrollChanged);
    _runToken++;
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _restart() {
    _runToken++;
    _timer?.cancel();
    _running = false;
    if (_controller.hasClients && _controller.offset > 0.0) {
      _controller.jumpTo(0.0);
    }
    if (mounted && _opacity != 1.0) {
      setState(() => _opacity = 1.0);
    }
  }

  void _startIfNeeded() {
    if (_running || !mounted) return;
    if (_parentScrolling?.value ?? false) return;
    _running = true;
    _runLoop(_runToken);
  }

  Future<void> _sleep(Duration d, int token) async {
    final completer = Completer<void>();
    _timer?.cancel();
    _timer = Timer(d, () {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
    if (!mounted || token != _runToken) {
      throw const _MarqueeCancelled();
    }
  }

  Future<void> _runLoop(int token) async {
    try {
      while (mounted && token == _runToken) {
        await _sleep(widget.startPause, token);
        if (!_controller.hasClients || (_parentScrolling?.value ?? false)) {
          _running = false;
          return;
        }
        final maxExtent = _controller.position.maxScrollExtent;
        if (maxExtent <= 2.0) {
          _running = false;
          return;
        }

        final travelMs = ((maxExtent / widget.pixelsPerSecond) * 1000).round();
        await _controller.animateTo(
          maxExtent,
          duration: Duration(milliseconds: travelMs),
          curve: Curves.linear,
        );
        if (!mounted || token != _runToken) return;

        await _sleep(widget.endPause, token);

        setState(() => _opacity = 0.0);
        await _sleep(const Duration(milliseconds: 320), token);
        if (_controller.hasClients) _controller.jumpTo(0.0);
        setState(() => _opacity = 1.0);
        await _sleep(const Duration(milliseconds: 320), token);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (key != _lastMeasuredKey || (maxW - _lastMeasuredWidth).abs() > 1.0) {
          _lastMeasuredKey = key;
          _lastMeasuredWidth = maxW;
          final painter = TextPainter(
            text: span,
            maxLines: 1,
            textDirection: Directionality.of(context),
          )..layout(maxWidth: double.infinity);
          _cachedOverflows = painter.width > maxW + 1.0;
        }

        if (!_cachedOverflows) {
          return Text.rich(
            span,
            maxLines: 1,
            overflow: TextOverflow.clip,
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startIfNeeded();
        });

        return AnimatedOpacity(
          opacity: _opacity,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          child: ClipRect(
            child: SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Text.rich(
                  span,
                  maxLines: 1,
                  softWrap: false,
                ),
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

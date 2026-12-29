import 'dart:async';

import 'package:flutter/material.dart';

/// Lightweight, single-line horizontal marquee for overflowing text.
/// Only creates/animates a [ScrollController] when the text actually overflows
/// its available width, so short strings render with zero overhead.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration pauseDuration;
  final double pixelsPerSecond;

  const MarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.pauseDuration = const Duration(milliseconds: 1400),
    this.pixelsPerSecond = 34.0,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  final ScrollController _controller = ScrollController();
  Timer? _timer;
  bool _running = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startLoopIfNeeded() {
    if (_running || _disposed) return;
    _running = true;
    _scheduleCycle();
  }

  void _scheduleCycle() {
    _timer?.cancel();
    _timer = Timer(widget.pauseDuration, () async {
      if (_disposed || !mounted || !_controller.hasClients) {
        _running = false;
        return;
      }
      final maxExtent = _controller.position.maxScrollExtent;
      if (maxExtent <= 2.0) {
        _running = false;
        return;
      }
      final ms =
          ((maxExtent / widget.pixelsPerSecond) * 1000).round().clamp(900, 9000);
      await _controller.animateTo(
        maxExtent,
        duration: Duration(milliseconds: ms),
        curve: Curves.linear,
      );
      if (_disposed || !mounted || !_controller.hasClients) return;
      _timer = Timer(widget.pauseDuration, () async {
        if (_disposed || !mounted || !_controller.hasClients) return;
        await _controller.animateTo(
          0.0,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
        );
        if (!_disposed && mounted) _scheduleCycle();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: double.infinity);

        final overflows = painter.width > constraints.maxWidth + 1.0;
        if (!overflows) {
          return Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: widget.style,
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startLoopIfNeeded();
        });

        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
            stops: [0.0, 0.90, 1.0],
          ).createShader(bounds),
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                widget.text,
                maxLines: 1,
                softWrap: false,
                style: widget.style,
              ),
            ),
          ),
        );
      },
    );
  }
}

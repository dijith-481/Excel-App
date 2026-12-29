import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Finger-tracked Android 14+ (API 34+) predictive back wrapper for custom
/// `PageRouteBuilder` overlays (`EventDetailScreen`, `ExcelLegacyOverlay`,
/// `DeveloperCreditsSheet`) that do not use `MaterialPageRoute`'s
/// `PredictiveBackPageTransitionsBuilder`.
///
/// Only the **topmost** active route handles the gesture (`ModalRoute.of(context)?.isCurrent`).
class PredictiveBackWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onBack;
  final double maxScaleReduction;
  final double maxCornerRadius;
  final double maxShiftX;

  const PredictiveBackWrapper({
    super.key,
    required this.child,
    required this.onBack,
    this.maxScaleReduction = 0.11,
    this.maxCornerRadius = 30.0,
    this.maxShiftX = 28.0,
  });

  @override
  State<PredictiveBackWrapper> createState() => _PredictiveBackWrapperState();
}

class _PredictiveBackWrapperState extends State<PredictiveBackWrapper>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  double _progress = 0.0;
  double _resetStart = 0.0;
  int _swipeDirection = 1; // +1 = from left edge, -1 = from right edge
  bool _inGesture = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (!mounted) return;
        final t = Curves.easeOutCubic.transform(_resetController.value);
        setState(() => _progress = _resetStart * (1.0 - t));
      });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resetController.dispose();
    super.dispose();
  }

  bool get _isTopRoute {
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (!mounted || !_isTopRoute) return false;
    _resetController.stop();
    setState(() {
      _inGesture = true;
      _swipeDirection =
          backEvent.swipeEdge == SwipeEdge.left ? 1 : -1;
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!mounted || !_inGesture) return;
    setState(() {
      _progress = backEvent.progress.clamp(0.0, 1.0);
    });
  }

  @override
  void handleCommitBackGesture() {
    if (!mounted || !_inGesture) return;
    _inGesture = false;
    setState(() => _progress = 0.0);
    widget.onBack();
  }

  @override
  void handleCancelBackGesture() {
    if (!mounted || !_inGesture) return;
    _inGesture = false;
    _resetStart = _progress;
    _resetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    if (p <= 0.001) return widget.child;

    final scale = 1.0 - (widget.maxScaleReduction * p);
    final radius = widget.maxCornerRadius * p;
    final shiftX = _swipeDirection * widget.maxShiftX * p;

    return Transform.translate(
      offset: Offset(shiftX, 0),
      child: Transform.scale(
        scale: scale,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: widget.child,
        ),
      ),
    );
  }
}

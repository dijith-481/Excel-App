import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// A horizontal drag recognizer tuned for swipeable cards inside a vertical
/// `ListView`:
/// - Higher acceptance threshold (`26px` vs Flutter's `18px` `kTouchSlop`) so
///   the vertical `ListView` always wins vertical and slightly diagonal scrolls.
/// - Immediately rejects the gesture whenever vertical drift dominates
///   (`|dy| > |dx| * 0.70`), preventing accidental card swipes mid-scroll.
class StrictHorizontalDragRecognizer extends HorizontalDragGestureRecognizer {
  StrictHorizontalDragRecognizer({super.debugOwner});

  final Map<int, Offset> _origins = {};

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _origins[event.pointer] = event.position;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      final origin = _origins[event.pointer];
      if (origin != null) {
        final dx = (event.position.dx - origin.dx).abs();
        final dy = (event.position.dy - origin.dy).abs();
        // If vertical movement exceeds 50% of horizontal movement before the
        // card wins the arena, yield immediately to the parent vertical list.
        if ((dx > 4 || dy > 6) && dy > dx * 0.50) {
          _origins.remove(event.pointer);
          rejectGesture(event.pointer);
          return;
        }
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _origins.remove(event.pointer);
    }
    super.handleEvent(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    final slop = deviceTouchSlop ?? computeHitSlop(pointerDeviceKind, gestureSettings);
    return globalDistanceMoved.abs() > slop.clamp(24.0, 34.0);
  }

  @override
  void dispose() {
    _origins.clear();
    super.dispose();
  }
}

/// Drop-in wrapper that pairs [StrictHorizontalDragRecognizer] with an
/// optional tap handler so swipeable list cards never fight vertical scrolling.
class CardSwipeGestureDetector extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final GestureDragStartCallback? onHorizontalDragStart;
  final GestureDragUpdateCallback? onHorizontalDragUpdate;
  final GestureDragEndCallback? onHorizontalDragEnd;
  final GestureDragCancelCallback? onHorizontalDragCancel;

  const CardSwipeGestureDetector({
    super.key,
    required this.child,
    this.onTap,
    this.onHorizontalDragStart,
    this.onHorizontalDragUpdate,
    this.onHorizontalDragEnd,
    this.onHorizontalDragCancel,
  });

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        if (onTap != null)
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            () => TapGestureRecognizer(),
            (instance) {
              instance.onTap = onTap;
            },
          ),
        StrictHorizontalDragRecognizer: GestureRecognizerFactoryWithHandlers<
            StrictHorizontalDragRecognizer>(
          () => StrictHorizontalDragRecognizer(),
          (instance) {
            instance
              ..onStart = onHorizontalDragStart
              ..onUpdate = onHorizontalDragUpdate
              ..onEnd = onHorizontalDragEnd
              ..onCancel = onHorizontalDragCancel;
          },
        ),
      },
      child: child,
    );
  }
}

import 'package:flutter/material.dart';

/// Lightweight 120Hz coordinator that couples horizontal swipe gestures on a
/// card at `index` with ONLY its immediate top (`index - 1`) and bottom
/// (`index + 1`) neighbors.
///
/// Zero `setState`, zero full-list rebuilds: only the two adjacent cards'
/// `ValueNotifier<double>`s are ever notified.
class ExpressiveSwipeCoordinator {
  final Map<int, ValueNotifier<double>> _aboveInfluences = {};
  final Map<int, ValueNotifier<double>> _belowInfluences = {};
  int? _activeSource;

  /// Notifier carrying the `dx` of the card immediately **above** [index]
  /// (i.e. `index - 1`).
  ValueNotifier<double> aboveInfluenceFor(int index) {
    return _aboveInfluences.putIfAbsent(index, () => ValueNotifier<double>(0.0));
  }

  /// Notifier carrying the `dx` of the card immediately **below** [index]
  /// (i.e. `index + 1`).
  ValueNotifier<double> belowInfluenceFor(int index) {
    return _belowInfluences.putIfAbsent(index, () => ValueNotifier<double>(0.0));
  }

  /// Called by the card at [sourceIndex] whenever its horizontal drag updates.
  void reportSwipe(int sourceIndex, double dx) {
    if (_activeSource != null && _activeSource != sourceIndex) {
      _clearNeighbors(_activeSource!);
    }
    _activeSource = dx.abs() > 0.01 ? sourceIndex : null;

    final belowCard = _aboveInfluences[sourceIndex + 1];
    if (belowCard != null && belowCard.value != dx) {
      belowCard.value = dx;
    }
    final aboveCard = _belowInfluences[sourceIndex - 1];
    if (aboveCard != null && aboveCard.value != dx) {
      aboveCard.value = dx;
    }
  }

  void clearSwipe(int sourceIndex) {
    _clearNeighbors(sourceIndex);
    if (_activeSource == sourceIndex) {
      _activeSource = null;
    }
  }

  void _clearNeighbors(int sourceIndex) {
    final belowCard = _aboveInfluences[sourceIndex + 1];
    if (belowCard != null && belowCard.value != 0.0) {
      belowCard.value = 0.0;
    }
    final aboveCard = _belowInfluences[sourceIndex - 1];
    if (aboveCard != null && aboveCard.value != 0.0) {
      aboveCard.value = 0.0;
    }
  }

  void dispose() {
    for (final n in _aboveInfluences.values) {
      n.dispose();
    }
    for (final n in _belowInfluences.values) {
      n.dispose();
    }
    _aboveInfluences.clear();
    _belowInfluences.clear();
  }
}

/// Computes Material 3 Expressive grouped card corner radii:
/// - Single item: all corners `outerRadius`
/// - First item: top `outerRadius`, bottom `innerRadius`
/// - Middle items: all corners `innerRadius`
/// - Last item: top `innerRadius`, bottom `outerRadius`
///
/// When a card is being swiped ([selfSwipeFraction] in `0..1`), or its
/// immediate top/bottom neighbor is swiped ([aboveFraction] / [belowFraction]),
/// the facing inner edges smoothly round outward like Android 16 notifications.
class ExpressiveGroupRadius {
  static const double defaultOuter = 28.0;
  static const double defaultInner = 8.0;
  static const double groupedGap = 4.0;

  static BorderRadius compute({
    required int index,
    required int count,
    double outer = defaultOuter,
    double inner = defaultInner,
    double selfSwipeFraction = 0.0,
    double aboveSwipeFraction = 0.0,
    double belowSwipeFraction = 0.0,
  }) {
    final isFirst = index <= 0;
    final isLast = count <= 1 || index >= count - 1;

    final selfT = selfSwipeFraction.clamp(0.0, 1.0);
    final aboveT = aboveSwipeFraction.clamp(0.0, 1.0);
    final belowT = belowSwipeFraction.clamp(0.0, 1.0);

    final baseTop = isFirst ? outer : inner;
    final baseBottom = isLast ? outer : inner;

    final topFactor = Curves.easeOutCubic.transform(
      selfT > aboveT ? selfT : aboveT,
    );
    final bottomFactor = Curves.easeOutCubic.transform(
      selfT > belowT ? selfT : belowT,
    );

    final detachRadius = outer * 0.92;
    final topRadius =
        isFirst ? outer : baseTop + (detachRadius - baseTop) * topFactor;
    final bottomRadius = isLast
        ? outer
        : baseBottom + (detachRadius - baseBottom) * bottomFactor;

    return BorderRadius.vertical(
      top: Radius.circular(topRadius),
      bottom: Radius.circular(bottomRadius),
    );
  }
}

/// Computes the vertical parting offset for a card whose immediate neighbor
/// above or below is being dragged horizontally.
///
/// Matches Android 16 / M3 Expressive grouped-card physics: neighbors stay
/// locked horizontally to the list margins (`dx == 0`) while crisply parting
/// vertically away from the detached card.
Offset expressiveNeighborOffset({
  required double aboveDx,
  required double belowDx,
  double maxDrag = 114.0,
}) {
  if (aboveDx.abs() < 0.5 && belowDx.abs() < 0.5) return Offset.zero;

  final aboveFrac = Curves.easeOutCubic.transform(
    (aboveDx.abs() / (maxDrag * 0.7)).clamp(0.0, 1.0),
  );
  final belowFrac = Curves.easeOutCubic.transform(
    (belowDx.abs() / (maxDrag * 0.7)).clamp(0.0, 1.0),
  );

  // Top neighbor (belowDx > 0) parts UP; bottom neighbor (aboveDx > 0) parts DOWN.
  final shiftY = (aboveFrac * 6.0) - (belowFrac * 6.0);
  return Offset(0.0, shiftY);
}

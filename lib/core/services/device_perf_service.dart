import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

enum PerfTier {
  /// Flagship GPUs: subtle capped blur allowed on static chrome, soft shadows.
  high,

  /// Default for 120Hz mid-range Android: 0.5x baked bg, zero live BackdropFilter,
  /// crisp lightweight borders, minimal shadows.
  balanced,

  /// Low-end / thermally throttled GPUs: 0.35x baked bg, 100% opaque cards/sheets,
  /// zero BoxShadows, lower texture decode cap, disabled marquee/zoom flair.
  lite,
}

class DevicePerfService {
  DevicePerfService._();
  static final DevicePerfService instance = DevicePerfService._();

  final ValueNotifier<PerfTier> tierNotifier =
      ValueNotifier<PerfTier>(PerfTier.balanced);

  PerfTier get tier => tierNotifier.value;
  bool get isLite => tier == PerfTier.lite;
  bool get allowLiveBlur => tier == PerfTier.high;
  bool get allowShadows => tier != PerfTier.lite;
  bool get allowDecorativeAnimations => tier != PerfTier.lite;

  /// Background bake scale relative to physical pixels (background is soft/blurred).
  double get backgroundBakeScale => switch (tier) {
        PerfTier.high => 0.55,
        PerfTier.balanced => 0.45,
        PerfTier.lite => 0.32,
      };

  /// Hard ceiling on decoded image width in physical pixels.
  int get maxImageDecodeWidth => switch (tier) {
        PerfTier.high => 1080,
        PerfTier.balanced => 840,
        PerfTier.lite => 640,
      };

  final Queue<int> _recentRasterUs = Queue<int>();
  bool _initialized = false;
  bool _userLocked = false;
  int _consecutiveSlowWindows = 0;

  void init() {
    if (_initialized) return;
    _initialized = true;

    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  /// Manual override (e.g. a "Battery / Smooth Mode" toggle in Profile).
  void setManualTier(PerfTier next) {
    _userLocked = true;
    tierNotifier.value = next;
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    if (_userLocked || tier == PerfTier.lite) return;

    for (final t in timings) {
      final rasterUs = t.rasterDuration.inMicroseconds;
      // Ignore idle/cold-start single spikes (> 80ms) so shader warmup doesn't false-trigger.
      if (rasterUs <= 0 || rasterUs > 80000) continue;
      _recentRasterUs.addLast(rasterUs);
      if (_recentRasterUs.length > 30) {
        _recentRasterUs.removeFirst();
      }
    }

    if (_recentRasterUs.length < 30) return;

    int sum = 0;
    for (final v in _recentRasterUs) {
      sum += v;
    }
    final avgMs = (sum / _recentRasterUs.length) / 1000.0;

    if (avgMs > 10.5) {
      _consecutiveSlowWindows++;
      _recentRasterUs.clear();
      if (_consecutiveSlowWindows >= 3) {
        tierNotifier.value = PerfTier.lite;
      }
    } else {
      _consecutiveSlowWindows = 0;
    }
  }
}

import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PerfTier {
  /// Original full design: live frosted blur, soft shadows, full animations.
  high,

  /// Balanced fallback: 0.45x baked bg, zero live BackdropFilter, crisp borders.
  balanced,

  /// Low-power / smooth mode: opaque cards, zero BoxShadows, lower decode cap.
  lite,
}

class DevicePerfService {
  DevicePerfService._();
  static final DevicePerfService instance = DevicePerfService._();

  static const String _prefKey = 'perf_tier_override_v1';

  /// Always start in the original full visual design unless the user saved
  /// Low-Power Mode or sustained severe frame drops trigger auto-fallback.
  final ValueNotifier<PerfTier> tierNotifier =
      ValueNotifier<PerfTier>(PerfTier.high);

  /// Optional UI callback invoked once when auto-fallback switches to [PerfTier.lite].
  VoidCallback? onAutoDowngraded;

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

  void init({SharedPreferences? prefs}) {
    if (prefs != null) {
      _applySaved(prefs.getString(_prefKey));
    } else if (!_initialized) {
      unawaited(_restorePreference());
    }
    if (_initialized) return;
    _initialized = true;
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _applySaved(String? saved) {
    if (saved == 'lite') {
      _userLocked = true;
      tierNotifier.value = PerfTier.lite;
    } else if (saved == 'high') {
      _userLocked = true;
      tierNotifier.value = PerfTier.high;
    } else if (saved == 'balanced') {
      _userLocked = true;
      tierNotifier.value = PerfTier.balanced;
    }
  }

  Future<void> _restorePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _applySaved(prefs.getString(_prefKey));
    } catch (_) {
      // Keep default PerfTier.high.
    }
  }

  /// Manual override (persisted across restarts via SharedPreferences).
  void setManualTier(PerfTier next) {
    _userLocked = true;
    _consecutiveSlowWindows = 0;
    _recentRasterUs.clear();
    tierNotifier.value = next;
    unawaited(_savePreference(next));
  }

  Future<void> _savePreference(PerfTier next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, next.name);
    } catch (_) {
      // Non-fatal: in-memory toggle still takes effect immediately.
    }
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

    // Conservative threshold (>28ms sustained across 4x30 frames = ~120 slow frames)
    // so mid-range phones like Galaxy A52 stay on the original full design.
    if (avgMs > 28.0) {
      _consecutiveSlowWindows++;
      _recentRasterUs.clear();
      if (_consecutiveSlowWindows >= 4) {
        tierNotifier.value = PerfTier.lite;
        onAutoDowngraded?.call();
      }
    } else {
      _consecutiveSlowWindows = 0;
    }
  }
}

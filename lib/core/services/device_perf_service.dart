import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const String _prefKey = 'perf_tier_override_v1';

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

  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;
    unawaited(_restorePreference());
  }

  Future<void> _restorePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'lite') {
        tierNotifier.value = PerfTier.lite;
      } else if (saved == 'high') {
        tierNotifier.value = PerfTier.high;
      } else {
        tierNotifier.value = PerfTier.balanced;
      }
    } catch (_) {
      tierNotifier.value = PerfTier.balanced;
    }
  }

  /// Manual override (persisted across restarts via SharedPreferences).
  void setManualTier(PerfTier next) {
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
}

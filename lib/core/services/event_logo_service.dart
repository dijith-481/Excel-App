import 'dart:ui';

/// Resolves optimized R2 event logos (400x400 trimmed WebP) and their
/// matching dominant accent colors for every event.
///
/// Events in [_mappedEventIds] map directly to `event_logos/{id}.webp`.
/// Any other event deterministically maps to one of the 7 cosmic fallback icons
/// using a stable hash so the assignment stays identical across restarts.
class EventLogoService {
  EventLogoService._();

  static const String baseUrl =
      'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/event_logos';

  static const Set<int> _mappedEventIds = {
    1, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22,
    23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40,
    41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 53, 54, 55,
  };

  static const List<String> _fallbackSlugs = [
    'planet',
    'star',
    'galaxy',
    'nebula',
    'comet',
    'crescent_moon',
    'black_hole',
  ];

  static const Map<int, Color> _eventAccents = {
    1: Color(0xFF3F4481),
    3: Color(0xFF7D3830),
    5: Color(0xFF935443),
    6: Color(0xFF387154),
    7: Color(0xFF386B71),
    8: Color(0xFF866022),
    9: Color(0xFF79392F),
    10: Color(0xFF385E71),
    11: Color(0xFF3F5D7F),
    12: Color(0xFF905247),
    13: Color(0xFF38715B),
    14: Color(0xFF386A71),
    15: Color(0xFF387153),
    16: Color(0xFF825F26),
    17: Color(0xFF5D3D7D),
    18: Color(0xFF3D5D7B),
    19: Color(0xFF905146),
    20: Color(0xFF905346),
    21: Color(0xFF385571),
    22: Color(0xFF385671),
    23: Color(0xFF477C90),
    24: Color(0xFF3C4F79),
    25: Color(0xFF945543),
    26: Color(0xFF674388),
    27: Color(0xFF813F49),
    28: Color(0xFF905347),
    29: Color(0xFF5D4287),
    30: Color(0xFF4D3871),
    31: Color(0xFF3E517E),
    32: Color(0xFF5D3F7F),
    33: Color(0xFF3E527E),
    34: Color(0xFF387158),
    35: Color(0xFF387152),
    36: Color(0xFF3D4F7C),
    37: Color(0xFF386771),
    38: Color(0xFF38716D),
    39: Color(0xFF5D3F7F),
    40: Color(0xFF387153),
    41: Color(0xFF97523F),
    42: Color(0xFF974F3F),
    43: Color(0xFF965340),
    44: Color(0xFF387159),
    45: Color(0xFF905347),
    46: Color(0xFF9C523A),
    47: Color(0xFF915A45),
    48: Color(0xFF3D507B),
    49: Color(0xFF8F7746),
    50: Color(0xFF925B44),
    51: Color(0xFF387169),
    53: Color(0xFF386871),
    54: Color(0xFF38714F),
    55: Color(0xFF905247),
  };

  static const Map<String, Color> _fallbackAccents = {
    'planet': Color(0xFF3D4D7B),
    'star': Color(0xFF947439),
    'galaxy': Color(0xFF523871),
    'nebula': Color(0xFF904D46),
    'comet': Color(0xFF3D6B7C),
    'crescent_moon': Color(0xFF438765),
    'black_hole': Color(0xFF71383C),
  };

  static String _fallbackSlug(int eventId, String? eventName) {
    final seed = (eventName != null && eventName.trim().isNotEmpty)
        ? eventName.trim().toLowerCase()
        : '$eventId';
    return _fallbackSlugs[_stableHash(seed) % _fallbackSlugs.length];
  }

  /// Returns the R2 WebP URL for an event logo (400x400, ideal for list cards).
  /// Falls back deterministically to one of the 7 cosmic icons when [eventId]
  /// is not in the curated 52-event list.
  static String resolveUrl({required int eventId, String? eventName}) {
    if (_mappedEventIds.contains(eventId)) {
      return '$baseUrl/$eventId.webp';
    }
    return '$baseUrl/fallback/${_fallbackSlug(eventId, eventName)}.webp';
  }

  /// Returns the high-resolution R2 WebP URL (768x768) for the Event Detail
  /// hero banner so it stays crisp with zero upscaling blur.
  static String resolveHdUrl({required int eventId, String? eventName}) {
    if (_mappedEventIds.contains(eventId)) {
      return '$baseUrl/hd/$eventId.webp';
    }
    return '$baseUrl/hd/fallback/${_fallbackSlug(eventId, eventName)}.webp';
  }

  /// Returns the dominant accent color extracted directly from the event's
  /// logo artwork (or its deterministic cosmic fallback icon).
  static Color accentColor({required int eventId, String? eventName}) {
    final direct = _eventAccents[eventId];
    if (direct != null) return direct;
    final slug = _fallbackSlug(eventId, eventName);
    return _fallbackAccents[slug] ?? const Color(0xFF3D4D7B);
  }

  /// Stable 32-bit FNV-1a hash so fallback assignment never shifts across
  /// Dart VM runs or platforms.
  static int _stableHash(String input) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}

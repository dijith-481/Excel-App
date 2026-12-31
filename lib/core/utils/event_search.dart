import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:fuzzywuzzy/fuzzywuzzy.dart';

/// Shared normalization & priority-ordered fuzzy search helpers for Discover
/// and Schedule screens.
class EventSearch {
  static final RegExp tokenSplitter = RegExp(r'[\s_\-]+');
  static final RegExp multiSpace = RegExp(r'\s+');

  /// Normalizes backend enum/category strings such as `general_tech`, `cs_tech`,
  /// `non_tech` into a lowercase searchable form with aliases.
  static String normalizeCategory(String raw) {
    final cleaned = raw
        .toLowerCase()
        .trim()
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(multiSpace, ' ');
    if (cleaned == 'general tech') return 'general tech gen tech';
    if (cleaned == 'cs tech') return 'cs tech computer science';
    if (cleaned == 'non tech') return 'non tech';
    return cleaned;
  }

  /// Priority-ordered fuzzy match score for an [EventModel].
  ///
  /// Higher tiers strictly dominate lower tiers:
  /// 1. Name (1000–1300 exact/prefix/token/substring, 770–870 fuzzy)
  /// 2. Venue (560–660 exact/prefix/token/substring, 470–570 fuzzy)
  /// 3. Category & Event Type (360–410 substring/token, 280–380 fuzzy)
  /// 4. Event Heads (230–260 substring, 170–270 fuzzy)
  /// 5. About / Description (120–160 word/substring, 60–160 fuzzy)
  static int scoreEvent(
    EventModel e,
    String query, {
    required RegExp wordBoundaryRe,
  }) {
    if (query.isEmpty) return 1;

    final name = e.name.toLowerCase().trim();
    final nameTokens = name.split(tokenSplitter);
    final venue = e.venue
        .toLowerCase()
        .trim()
        .replaceAll(',', ' ')
        .replaceAll(multiSpace, ' ');
    final venueTokens = venue.split(tokenSplitter);
    final catNorm = normalizeCategory(e.category);
    final typeNorm = normalizeCategory(e.eventType);
    final meta = '$catNorm $typeNorm'.trim();
    final heads = '${e.eventHead1?.name ?? ''} ${e.eventHead2?.name ?? ''}'
        .toLowerCase()
        .trim();
    final about = e.about.toLowerCase();

    // 1. Name (highest priority)
    if (name == query) return 1300;
    if (name.startsWith(query)) return 1200;
    if (nameTokens.any((t) => t.startsWith(query))) return 1100;
    if (name.contains(query)) return 1020;

    final namePartial = partialRatio(query, name);
    final nameTokenSet = tokenSetRatio(query, name);
    final bestNameFuzzy =
        namePartial > nameTokenSet ? namePartial : nameTokenSet;
    if (bestNameFuzzy >= 70) return 770 + bestNameFuzzy;

    // 2. Venue (second priority — full fuzzy support)
    if (venue.isNotEmpty) {
      if (venue == query) return 660;
      if (venue.startsWith(query)) return 630;
      if (venueTokens.any((t) => t.startsWith(query))) return 600;
      if (venue.contains(query)) return 560;

      final venuePartial = partialRatio(query, venue);
      final venueTokenSet = tokenSetRatio(query, venue);
      final bestVenueFuzzy =
          venuePartial > venueTokenSet ? venuePartial : venueTokenSet;
      if (bestVenueFuzzy >= 72) return 450 + bestVenueFuzzy;
    }

    // 3. Category & Event Type (third priority — normalized + fuzzy)
    if (meta.isNotEmpty) {
      if (meta.contains(query)) return 390;
      final metaFuzzy = tokenSetRatio(query, meta);
      final metaPartial = partialRatio(query, meta);
      final bestMeta = metaFuzzy > metaPartial ? metaFuzzy : metaPartial;
      if (bestMeta >= 75) return 260 + bestMeta;
    }

    // 4. Event Heads (fourth priority)
    if (heads.isNotEmpty) {
      if (heads.contains(query)) return 245;
      final headFuzzy = partialRatio(query, heads);
      if (headFuzzy >= 76) return 140 + headFuzzy;
    }

    // 5. About / Description (lowest priority — word boundary > substring > fuzzy)
    if (about.isNotEmpty) {
      if (wordBoundaryRe.hasMatch(about)) return 150;
      if (about.contains(query)) return 120;
      if (query.length >= 4) {
        final aboutFuzzy = partialRatio(query, about);
        if (aboutFuzzy >= 78) return 20 + aboutFuzzy;
      }
    }

    return 0;
  }

  /// Priority-ordered fuzzy match score for a [CalendarEventModel].
  /// 1. Name
  /// 2. Venue
  /// 3. Category, Event Type & Round
  static int scoreCalendarEvent(CalendarEventModel e, String query) {
    if (query.isEmpty) return 1;

    final name = e.name.toLowerCase().trim();
    final nameTokens = name.split(tokenSplitter);
    final venue = e.venue
        .toLowerCase()
        .trim()
        .replaceAll(',', ' ')
        .replaceAll(multiSpace, ' ');
    final venueTokens = venue.split(tokenSplitter);
    final meta =
        '${normalizeCategory(e.category)} ${normalizeCategory(e.eventType)} ${e.round.toLowerCase().trim()}'
            .trim();

    // 1. Name
    if (name == query) return 1300;
    if (name.startsWith(query)) return 1200;
    if (nameTokens.any((t) => t.startsWith(query))) return 1100;
    if (name.contains(query)) return 1020;

    final namePartial = partialRatio(query, name);
    final nameTokenSet = tokenSetRatio(query, name);
    final bestNameFuzzy =
        namePartial > nameTokenSet ? namePartial : nameTokenSet;
    if (bestNameFuzzy >= 70) return 770 + bestNameFuzzy;

    // 2. Venue (full fuzzy support)
    if (venue.isNotEmpty) {
      if (venue == query) return 660;
      if (venue.startsWith(query)) return 630;
      if (venueTokens.any((t) => t.startsWith(query))) return 600;
      if (venue.contains(query)) return 560;

      final venuePartial = partialRatio(query, venue);
      final venueTokenSet = tokenSetRatio(query, venue);
      final bestVenueFuzzy =
          venuePartial > venueTokenSet ? venuePartial : venueTokenSet;
      if (bestVenueFuzzy >= 72) return 450 + bestVenueFuzzy;
    }

    // 3. Category, Event Type & Round
    if (meta.isNotEmpty) {
      if (meta.contains(query)) return 380;
      final metaFuzzy = tokenSetRatio(query, meta);
      final metaPartial = partialRatio(query, meta);
      final bestMeta = metaFuzzy > metaPartial ? metaFuzzy : metaPartial;
      if (bestMeta >= 75) return 260 + bestMeta;
    }

    return 0;
  }
}

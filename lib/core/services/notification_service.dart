import 'dart:convert';

import 'package:excelapp2025/features/event_detail/data/repository/team_result_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WinnerAlert {
  final int eventId;
  final String eventName;
  final String summary;
  final bool isRegistered;
  final bool isLiked;
  final bool isUnread;

  const WinnerAlert({
    required this.eventId,
    required this.eventName,
    required this.summary,
    required this.isRegistered,
    required this.isLiked,
    required this.isUnread,
  });
}

/// Checks published winner lists for the user's **Registered** and **Liked**
/// events with a 2-minute in-memory cache (avoids N+1 calls on repeated opens).
class NotificationService {
  static const String _seenKey = 'winner_notif_seen_event_ids';
  static const Duration _staleAfter = Duration(minutes: 2);
  static List<WinnerAlert>? _cachedAlerts;
  static DateTime? _cachedAt;
  static String _cachedKey = '';

  static Future<List<WinnerAlert>> fetchWinnerAlerts({
    required Map<int, String> eventNamesById,
    required Set<int> registeredIds,
    required Set<int> likedIds,
  }) async {
    final targetIds = <int>{...registeredIds, ...likedIds};
    if (targetIds.isEmpty) return const [];

    final cacheKey = (targetIds.toList()..sort()).join(',');
    if (_cachedAlerts != null &&
        _cachedAt != null &&
        _cachedKey == cacheKey &&
        DateTime.now().difference(_cachedAt!) <= _staleAfter) {
      return _cachedAlerts!;
    }

    final prefs = await SharedPreferences.getInstance();
    final rawSeen = prefs.getString(_seenKey);
    final Set<int> seenIds = rawSeen == null
        ? <int>{}
        : (jsonDecode(rawSeen) as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toSet();

    final alerts = <WinnerAlert>[];
    await Future.wait(
      targetIds.map((eventId) async {
        try {
          final res = await TeamResultRepo.fetchEventResults(eventId);
          if (res.results.isEmpty) return;
          final top3 = res.results
              .take(3)
              .map((r) => '${r.position}. ${r.displayName}')
              .join('  ·  ');
          final fallbackName = res.results.first.eventName.trim();
          final name = (eventNamesById[eventId]?.trim().isNotEmpty ?? false)
              ? eventNamesById[eventId]!
              : (fallbackName.isNotEmpty ? fallbackName : 'Event #$eventId');
          alerts.add(
            WinnerAlert(
              eventId: eventId,
              eventName: name,
              summary: top3,
              isRegistered: registeredIds.contains(eventId),
              isLiked: likedIds.contains(eventId),
              isUnread: !seenIds.contains(eventId),
            ),
          );
        } catch (_) {
          // Ignore events with no results or offline errors.
        }
      }),
    );

    alerts.sort((a, b) {
      if (a.isUnread != b.isUnread) return a.isUnread ? -1 : 1;
      return a.eventName.compareTo(b.eventName);
    });
    _cachedAlerts = alerts;
    _cachedAt = DateTime.now();
    _cachedKey = cacheKey;
    return alerts;
  }

  static Future<void> markAllSeen(Iterable<int> eventIds) async {
    final prefs = await SharedPreferences.getInstance();
    final list = eventIds.toSet().toList();
    await prefs.setString(_seenKey, jsonEncode(list));
  }
}

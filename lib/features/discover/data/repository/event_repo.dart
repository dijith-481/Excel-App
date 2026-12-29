import 'dart:convert';

import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Event repository with **stale-while-revalidate (SWR)** caching:
/// - In-memory cache for 0ms reads across tab switches.
/// - Persistent `SharedPreferences` JSON cache for instant cold starts.
/// - Background network revalidation updates both caches seamlessly.
class EventRepo {
  static const String _cacheKey = 'excel_events_swr_cache_v1';
  static const String _cacheTimeKey = 'excel_events_swr_time_v1';

  static List<EventModel>? _memoryCache;
  static DateTime? _lastFetchTime;

  /// Returns cached events immediately (memory first, then disk), or null if none.
  Future<List<EventModel>?> getCachedEvents() async {
    if (_memoryCache != null && _memoryCache!.isNotEmpty) {
      return _memoryCache;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final events = decoded
          .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (events.isNotEmpty) {
        _memoryCache = events;
        final ts = prefs.getInt(_cacheTimeKey);
        if (ts != null) {
          _lastFetchTime = DateTime.fromMillisecondsSinceEpoch(ts);
        }
        return events;
      }
    } catch (_) {
      // Corrupt cache should never crash the app; fall through to network.
    }
    return null;
  }

  /// True if the cache is older than [maxAge] (defaults to 2 minutes).
  bool isCacheStale({Duration maxAge = const Duration(minutes: 2)}) {
    final last = _lastFetchTime;
    if (last == null) return true;
    return DateTime.now().difference(last) > maxAge;
  }

  /// Fetches fresh events from the API and updates both memory & disk caches.
  Future<List<EventModel>> fetchEvents() async {
    try {
      final response = await ApiService.get(
        '/events/',
        baseUrl: ApiService.eventsTestingUrl,
      );
      final data = response as List<dynamic>;
      final events = data
          .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
          .toList();

      _memoryCache = events;
      _lastFetchTime = DateTime.now();

      // Persist asynchronously so UI emission isn't blocked by disk I/O
      _persistCache(events);
      return events;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _persistCache(List<EventModel> events) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(events.map((e) => e.toJson()).toList());
      await prefs.setString(_cacheKey, encoded);
      await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // Non-fatal: in-memory cache is still valid for this session.
    }
  }
}

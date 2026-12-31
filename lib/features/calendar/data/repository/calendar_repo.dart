import 'dart:convert';
import 'dart:developer';

import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalendarRepo {
  static const String _cacheKey = 'excel_schedule_swr_cache_v1';
  static const String _cacheTimeKey = 'excel_schedule_swr_time_v1';
  static const Duration _staleAfter = Duration(minutes: 2);

  static List<CalendarEventModel>? _memCache;
  static DateTime? _memCacheAt;

  /// Returns cached schedule events instantly (0ms) from memory or disk.
  Future<List<CalendarEventModel>?> getCachedEvents() async {
    if (_memCache != null && _memCache!.isNotEmpty) {
      return _memCache;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => CalendarEventModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isEmpty) return null;
      _memCache = list;
      final ts = prefs.getInt(_cacheTimeKey);
      if (ts != null) {
        _memCacheAt = DateTime.fromMillisecondsSinceEpoch(ts);
      }
      return list;
    } catch (e) {
      log('Error reading schedule cache: $e');
      return null;
    }
  }

  /// True if cached schedule is missing or older than [_staleAfter].
  bool isCacheStale() {
    if (_memCacheAt == null) return true;
    return DateTime.now().difference(_memCacheAt!) > _staleAfter;
  }

  Future<List<CalendarEventModel>> fetchAllEvents() async {
    try {
      final response = await ApiService.get(
        '/schedule',
        baseUrl: ApiService.eventsTestingUrl,
      );

      final data = response as List<dynamic>;
      final allEvents = <CalendarEventModel>[];

      for (final dayData in data) {
        final dayNum = (dayData['day'] as num?)?.toInt();
        final events = dayData['events'] as List<dynamic>? ?? [];
        for (final eventJson in events) {
          try {
            allEvents.add(
              CalendarEventModel.fromJson(
                eventJson as Map<String, dynamic>,
                fallbackDay: dayNum,
              ),
            );
          } catch (e) {
            log('Error parsing event: $e');
          }
        }
      }

      // Persist SWR cache in memory + SharedPreferences
      _memCache = allEvents;
      _memCacheAt = DateTime.now();
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString(
          _cacheKey,
          jsonEncode(allEvents.map((e) => e.toJson()).toList()),
        );
        prefs.setInt(_cacheTimeKey, _memCacheAt!.millisecondsSinceEpoch);
      });

      return allEvents;
    } catch (e) {
      log('Error fetching schedule: $e');
      rethrow;
    }
  }
}

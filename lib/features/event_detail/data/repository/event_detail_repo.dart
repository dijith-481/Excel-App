import 'dart:developer';

import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/core/api/services/auth_service.dart';
import 'package:excelapp2025/features/event_detail/data/models/event_detail_model.dart';

class EventDetailRepo {
  static const Duration _staleAfter = Duration(minutes: 2);
  static final Map<int, (EventDetailModel, DateTime)> _cache = {};
  static final Map<int, Future<EventDetailModel>> _inFlight = {};

  static EventDetailModel? getCachedSync(int eventId) => _cache[eventId]?.$1;

  static bool isCacheStale(int eventId) {
    final entry = _cache[eventId];
    if (entry == null) return true;
    return DateTime.now().difference(entry.$2) > _staleAfter;
  }

  static void invalidate(int eventId) => _cache.remove(eventId);

  Future<EventDetailModel> fetchEventDetail(int eventId) {
    final existing = _inFlight[eventId];
    if (existing != null) return existing;

    final future = _doFetch(eventId);
    _inFlight[eventId] = future;
    future.whenComplete(() => _inFlight.remove(eventId));
    return future;
  }

  Future<EventDetailModel> _doFetch(int eventId) async {
    try {
      final token = await AuthService.getToken();
      final response = await ApiService.get(
        '/events/$eventId',
        baseUrl: ApiService.eventsTestingUrl,
        headers: token.isNotEmpty
            ? ApiService.authHeaders(token)
            : ApiService.defaultHeaders,
      );

      if (response == null || response is! Map<String, dynamic>) {
        throw Exception('Invalid response format');
      }

      final detail = EventDetailModel.fromJson(response);
      _cache[eventId] = (detail, DateTime.now());
      return detail;
    } catch (e) {
      log('EventDetailRepo: Error fetching event detail: $e');
      rethrow;
    }
  }
}

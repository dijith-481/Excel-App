import 'package:excelapp2025/core/api/routes/api_routes.dart';
import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/core/api/services/auth_service.dart';
import 'package:excelapp2025/features/event_detail/data/models/team_result_models.dart';
import 'package:flutter/foundation.dart';

/// Repository wrapping real `Excel-Events-Service` endpoints for:
/// - Creating/registering/switching teams (`TeamController`, `RegistrationController`)
/// - Fetching event winners/results (`ResultController`, `EventController`)
class TeamResultRepo {
  static Future<TeamModel> createTeam({
    required int eventId,
    required String name,
    String? ambassadorCode,
  }) async {
    final token = await AuthService.getToken();
    final body = <String, dynamic>{
      'name': name.trim(),
      'eventId': eventId,
      if (ambassadorCode != null && ambassadorCode.trim().isNotEmpty)
        'ambassadorCode': ambassadorCode.trim(),
    };
    debugPrint('[TeamResultRepo] POST ${ApiRoutes.teams} body=$body');
    try {
      final response = await ApiService.post(
        ApiRoutes.teams,
        baseUrl: ApiService.eventsTestingUrl,
        headers: ApiService.authHeaders(token),
        body: body,
      );
      debugPrint('[TeamResultRepo] createTeam OK: $response');
      return TeamModel.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      debugPrint('[TeamResultRepo] createTeam FAILED: $e');
      rethrow;
    }
  }

  static Future<void> registerWithTeam({
    required int eventId,
    required int teamId,
    String? ambassadorCode,
  }) async {
    final token = await AuthService.getToken();
    final body = <String, dynamic>{
      'eventId': eventId,
      'teamId': teamId,
      if (ambassadorCode != null && ambassadorCode.trim().isNotEmpty)
        'ambassadorCode': ambassadorCode.trim(),
    };
    debugPrint('[TeamResultRepo] POST ${ApiRoutes.registeredEvents} body=$body');
    try {
      final res = await ApiService.post(
        ApiRoutes.registeredEvents,
        baseUrl: ApiService.eventsTestingUrl,
        headers: ApiService.authHeaders(token),
        body: body,
      );
      debugPrint('[TeamResultRepo] registerWithTeam OK: $res');
      invalidateTeamCache(teamId);
      invalidateRegistrationCache(eventId);
    } catch (e) {
      debugPrint('[TeamResultRepo] registerWithTeam FAILED: $e');
      rethrow;
    }
  }

  static Future<void> changeTeam({
    required int eventId,
    required int teamId,
    String? ambassadorCode,
  }) async {
    final token = await AuthService.getToken();
    final fullUri =
        '${ApiService.eventsTestingUrl}${ApiRoutes.registrationTeam}';
    final body = <String, dynamic>{
      'eventId': eventId,
      'teamId': teamId,
      if (ambassadorCode != null && ambassadorCode.trim().isNotEmpty)
        'ambassadorCode': ambassadorCode.trim(),
    };
    debugPrint('[TeamResultRepo] PUT $fullUri body=$body');
    try {
      final res = await ApiService.putUrl(
        fullUri,
        headers: ApiService.authHeaders(token),
        body: body,
      );
      debugPrint('[TeamResultRepo] changeTeam OK: $res');
      invalidateTeamCache(teamId);
      invalidateRegistrationCache(eventId);
    } catch (e) {
      debugPrint('[TeamResultRepo] changeTeam FAILED: $e');
      rethrow;
    }
  }

  // In-memory SWR caches (2-minute staleTime) to prevent N+1 / duplicate calls.
  static const Duration _staleAfter = Duration(minutes: 2);
  static final Map<int, (EventResultsResponse, DateTime)> _resultsCache = {};
  static final Map<int, (Map<String, dynamic>, DateTime)> _teamCache = {};
  static final Map<int, (Map<String, dynamic>, DateTime)> _regStatusCache = {};
  static (Set<int>, DateTime)? _resultsOutIdsCache;

  /// Synchronous cached lookup for an event's results (null if not fetched).
  static EventResultsResponse? getCachedResults(int eventId) {
    final cached = _resultsCache[eventId];
    return cached?.$1;
  }

  /// Synchronous cached lookup for event IDs that have winners published.
  static Set<int> getCachedResultsOutIds() {
    return _resultsOutIdsCache?.$1 ?? const {};
  }

  /// Fetches `GET /api/events/results_out` once (SWR cached for 2 minutes)
  /// so event cards can show winner indicators without N+1 calls.
  static Future<Set<int>> fetchResultsOutIds() async {
    final cached = _resultsOutIdsCache;
    if (cached != null &&
        DateTime.now().difference(cached.$2) <= _staleAfter) {
      return cached.$1;
    }
    try {
      final res = await ApiService.get(
        ApiRoutes.resultsOut,
        baseUrl: ApiService.eventsTestingUrl,
      );
      final ids = <int>{};
      if (res is List) {
        for (final item in res) {
          if (item is int) {
            ids.add(item);
          } else if (item is Map<String, dynamic>) {
            final id = (item['id'] as num?)?.toInt() ??
                (item['eventId'] as num?)?.toInt();
            if (id != null && id > 0) ids.add(id);
          }
        }
      }
      final unmod = Set<int>.unmodifiable(ids);
      _resultsOutIdsCache = (unmod, DateTime.now());
      return unmod;
    } catch (e) {
      debugPrint('[TeamResultRepo] fetchResultsOutIds failed: $e');
      return _resultsOutIdsCache?.$1 ?? const {};
    }
  }

  static void invalidateTeamCache([int? teamId]) {
    if (teamId != null) {
      _teamCache.remove(teamId);
    } else {
      _teamCache.clear();
    }
  }

  static void invalidateRegistrationCache([int? eventId]) {
    if (eventId != null) {
      _regStatusCache.remove(eventId);
    } else {
      _regStatusCache.clear();
    }
  }

  /// Synchronous 0ms cache lookup for registration status (null if missing/stale).
  static Map<String, dynamic>? getCachedRegistrationStatus(int eventId) {
    final cached = _regStatusCache[eventId];
    if (cached != null &&
        DateTime.now().difference(cached.$2) <= _staleAfter) {
      return cached.$1;
    }
    return null;
  }

  /// Synchronous 0ms cache lookup for team details (null if missing/stale).
  static Map<String, dynamic>? getCachedTeamDetails(int teamId) {
    final cached = _teamCache[teamId];
    if (cached != null &&
        DateTime.now().difference(cached.$2) <= _staleAfter) {
      return cached.$1;
    }
    return null;
  }

  static Future<EventResultsResponse> fetchEventResults(int eventId) async {
    final cached = _resultsCache[eventId];
    if (cached != null &&
        DateTime.now().difference(cached.$2) <= _staleAfter) {
      return cached.$1;
    }
    final response = await ApiService.get(
      ApiRoutes.resultsByEvent(eventId),
      baseUrl: ApiService.eventsTestingUrl,
    );
    final parsed = EventResultsResponse.fromJson(response);
    _resultsCache[eventId] = (parsed, DateTime.now());
    return parsed;
  }

  /// Checks `GET /api/registration/{eventId}` for the signed-in user,
  /// cached in memory for 2 minutes (0ms repeat opens, no N+1 refetches).
  static Future<Map<String, dynamic>> fetchRegistrationStatus(
    int eventId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = getCachedRegistrationStatus(eventId);
      if (cached != null) return cached;
    }
    final token = await AuthService.getToken();
    if (token.isEmpty) return {'registered': false, 'teamId': null};
    final res = await ApiService.get(
      '${ApiRoutes.registeredEvents}/$eventId',
      baseUrl: ApiService.eventsTestingUrl,
      headers: ApiService.authHeaders(token),
    );
    Map<String, dynamic> parsed = {'registered': false, 'teamId': null};
    if (res is bool) {
      parsed = {'registered': res, 'teamId': null};
    } else if (res is Map<String, dynamic>) {
      final tid = (res['teamId'] as num?)?.toInt();
      parsed = {
        'registered': true,
        'teamId': (tid != null && tid > 0) ? tid : null,
      };
    }
    _regStatusCache[eventId] = (parsed, DateTime.now());
    return parsed;
  }

  /// Fetches `GET /api/Team/{teamId}` returning team name & members list,
  /// cached in memory for 2 minutes to prevent repeat calls.
  static Future<Map<String, dynamic>?> fetchTeamDetails(
    int teamId, {
    bool forceRefresh = false,
  }) async {
    if (teamId <= 0) return null;
    if (!forceRefresh) {
      final cached = _teamCache[teamId];
      if (cached != null &&
          DateTime.now().difference(cached.$2) <= _staleAfter) {
        return cached.$1;
      }
    }
    final token = await AuthService.getToken();
    if (token.isEmpty) return null;
    final res = await ApiService.get(
      ApiRoutes.teamById(teamId),
      baseUrl: ApiService.eventsTestingUrl,
      headers: ApiService.authHeaders(token),
    );
    if (res is Map<String, dynamic>) {
      _teamCache[teamId] = (res, DateTime.now());
      return res;
    }
    return null;
  }
}

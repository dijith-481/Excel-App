/// Team DTO matching `Excel-Events-Service` `Team` / `DataForAddingTeamDto`.
class TeamModel {
  final int id;
  final String name;
  final int eventId;

  const TeamModel({
    required this.id,
    required this.name,
    required this.eventId,
  });

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    return TeamModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      eventId: (json['eventId'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Winner / Result DTO matching `Excel-Events-Service` `ResultForViewDto`.
class EventResultItem {
  final int id;
  final int eventId;
  final int excelId;
  final int teamId;
  final int position;
  final String name;
  final String teamName;
  final String teamMembers;
  final String eventName;

  const EventResultItem({
    required this.id,
    required this.eventId,
    required this.excelId,
    required this.teamId,
    required this.position,
    required this.name,
    required this.teamName,
    required this.teamMembers,
    this.eventName = '',
  });

  String get displayName =>
      teamName.trim().isNotEmpty ? teamName.trim() : name.trim();

  factory EventResultItem.fromJson(Map<String, dynamic> json) {
    final ev = json['event'];
    final evName = ev is Map<String, dynamic> ? (ev['name'] ?? '').toString() : '';
    return EventResultItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      eventId: (json['eventId'] as num?)?.toInt() ?? 0,
      excelId: (json['excelId'] as num?)?.toInt() ?? 0,
      teamId: (json['teamId'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      teamName: (json['teamName'] ?? '').toString(),
      teamMembers: (json['teamMembers'] ?? '').toString(),
      eventName: evName,
    );
  }
}

/// Wrapper DTO matching `ResultForListViewDto`.
class EventResultsResponse {
  final bool isTeam;
  final List<EventResultItem> results;

  const EventResultsResponse({
    required this.isTeam,
    required this.results,
  });

  factory EventResultsResponse.fromJson(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final list = (raw['results'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(EventResultItem.fromJson)
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      return EventResultsResponse(
        isTeam: raw['isTeam'] == true,
        results: list,
      );
    }
    if (raw is List) {
      final list = raw
          .whereType<Map<String, dynamic>>()
          .map(EventResultItem.fromJson)
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      return EventResultsResponse(
        isTeam: list.any((e) => e.teamName.trim().isNotEmpty),
        results: list,
      );
    }
    return const EventResultsResponse(isTeam: false, results: []);
  }
}

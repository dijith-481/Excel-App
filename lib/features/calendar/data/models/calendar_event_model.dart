import 'package:intl/intl.dart';

class CalendarEventModel {
  static const Duration singleTimeLiveWindow = Duration(hours: 1);

  final int id;
  final String name;
  final String icon;
  final String eventType;
  final String category;
  final DateTime datetime;
  final DateTime? endDatetime;
  final String venue;
  final bool? needRegistration;
  final int roundId;
  final String round;
  final int day;

  CalendarEventModel({
    required this.id,
    required this.name,
    required this.icon,
    this.eventType = '',
    this.category = '',
    required this.datetime,
    this.endDatetime,
    required this.venue,
    this.needRegistration,
    this.roundId = 0,
    this.round = '',
    this.day = 0,
  });

  factory CalendarEventModel.fromJson(
    Map<String, dynamic> json, {
    int? fallbackDay,
  }) {
    final rawEnd = json['endDatetime'] ??
        json['end_datetime'] ??
        json['endTime'] ??
        json['end_time'] ??
        json['end'];
    DateTime? parsedEnd;
    if (rawEnd is String && rawEnd.trim().isNotEmpty) {
      parsedEnd = DateTime.tryParse(rawEnd.trim());
    }
    return CalendarEventModel(
      id: json['id'] as int,
      name: json['name'] as String,
      icon: json['icon'] as String? ?? '',
      eventType: json['eventType'] as String? ?? '',
      category: json['category'] as String? ?? '',
      datetime: DateTime.parse(json['datetime'] as String),
      endDatetime: parsedEnd,
      venue: json['venue'] as String? ?? '',
      needRegistration: json['needRegistration'] as bool?,
      roundId: (json['roundId'] as num?)?.toInt() ?? 0,
      round: json['round'] as String? ?? '',
      day: (json['day'] as num?)?.toInt() ?? fallbackDay ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'eventType': eventType,
      'category': category,
      'datetime': datetime.toIso8601String(),
      if (endDatetime != null) 'endDatetime': endDatetime!.toIso8601String(),
      'venue': venue,
      'needRegistration': needRegistration,
      'roundId': roundId,
      'round': round,
      'day': day,
    };
  }

  /// Effective end time: API end time when present, otherwise start + 1 hour.
  DateTime get effectiveEndDatetime =>
      endDatetime ?? datetime.add(singleTimeLiveWindow);

  /// True while the event is actively running.
  /// If only a single timestamp is available, stays live for 1 hour only.
  bool isLiveAt(DateTime now) {
    final start = datetime.toLocal();
    final end = effectiveEndDatetime.toLocal();
    return !now.isBefore(start) && now.isBefore(end);
  }

  /// True once the live window has elapsed (stale / finished).
  bool isStaleAt(DateTime now) => !now.isBefore(effectiveEndDatetime.toLocal());

  String get time => DateFormat('h:mm a').format(datetime).toLowerCase();
}

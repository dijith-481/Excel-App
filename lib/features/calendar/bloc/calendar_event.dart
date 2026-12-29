abstract class CalendarEvent {}

class LoadCalendarEventsEvent extends CalendarEvent {}

/// Explicit user-initiated pull-to-refresh: always hits the network.
class RefreshCalendarEventsEvent extends CalendarEvent {}

class SelectDateEvent extends CalendarEvent {
  final DateTime date;

  SelectDateEvent({required this.date});
}

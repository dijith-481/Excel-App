import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';

abstract class CalendarState {}

class CalendarInitial extends CalendarState {}

class CalendarLoading extends CalendarState {}

class CalendarLoaded extends CalendarState {
  final List<CalendarEventModel> events;
  final List<CalendarEventModel> allEvents;
  final Map<DateTime, List<CalendarEventModel>> eventsByDate;
  final DateTime selectedDate;
  final List<DateTime> availableDates;

  CalendarLoaded({
    required this.events,
    required this.selectedDate,
    required this.availableDates,
    List<CalendarEventModel>? allEvents,
    Map<DateTime, List<CalendarEventModel>>? eventsByDate,
  })  : allEvents = allEvents ?? events,
        eventsByDate = eventsByDate ?? const {};
}

class CalendarError extends CalendarState {
  final String message;

  CalendarError({required this.message});
}

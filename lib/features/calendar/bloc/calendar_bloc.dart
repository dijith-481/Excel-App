import 'package:excelapp2025/features/calendar/bloc/calendar_event.dart';
import 'package:excelapp2025/features/calendar/bloc/calendar_state.dart';
import 'package:excelapp2025/features/calendar/data/models/calendar_event_model.dart';
import 'package:excelapp2025/features/calendar/data/repository/calendar_repo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CalendarBloc extends Bloc<CalendarEvent, CalendarState> {
  final CalendarRepo calendarRepo;
  List<CalendarEventModel> _allEvents = const [];
  Map<DateTime, List<CalendarEventModel>> _groupedByDate = const {};
  List<DateTime> _availableDates = const [];

  CalendarBloc({required this.calendarRepo}) : super(CalendarInitial()) {
    on<LoadCalendarEventsEvent>(_onLoadCalendarEvents);
    on<RefreshCalendarEventsEvent>(_onRefreshCalendarEvents);
    on<SelectDateEvent>(_onSelectDate);
  }

  void _indexEvents(List<CalendarEventModel> raw) {
    final sorted = List<CalendarEventModel>.from(raw)
      ..sort((a, b) => a.datetime.compareTo(b.datetime));

    final map = <DateTime, List<CalendarEventModel>>{};
    for (final e in sorted) {
      final local = e.datetime.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      (map[dayKey] ??= <CalendarEventModel>[]).add(e);
    }

    final dates = map.keys.toList()..sort();
    _allEvents = List<CalendarEventModel>.unmodifiable(sorted);
    _groupedByDate = map.map(
      (k, v) => MapEntry(k, List<CalendarEventModel>.unmodifiable(v)),
    );
    _availableDates = List<DateTime>.unmodifiable(dates);
  }

  CalendarLoaded _buildLoadedState(DateTime selectedDate) {
    final dayKey =
        DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    return CalendarLoaded(
      events: _groupedByDate[dayKey] ?? const [],
      allEvents: _allEvents,
      eventsByDate: _groupedByDate,
      selectedDate: dayKey,
      availableDates: _availableDates,
    );
  }

  Future<void> _onLoadCalendarEvents(
    LoadCalendarEventsEvent event,
    Emitter<CalendarState> emit,
  ) async {
    final cached = await calendarRepo.getCachedEvents();
    final hasCache = cached != null && cached.isNotEmpty;
    if (hasCache) {
      _indexEvents(cached);
      final initialDate = _availableDates.isNotEmpty
          ? _availableDates.first
          : DateTime.now();
      emit(_buildLoadedState(initialDate));
      if (!calendarRepo.isCacheStale()) return;
    } else {
      emit(CalendarLoading());
    }

    try {
      final fresh = await calendarRepo.fetchAllEvents();
      _indexEvents(fresh);
      final currentSelected = state is CalendarLoaded
          ? (state as CalendarLoaded).selectedDate
          : (_availableDates.isNotEmpty
              ? _availableDates.first
              : DateTime.now());
      final resolvedDate = _availableDates.contains(currentSelected)
          ? currentSelected
          : (_availableDates.isNotEmpty
              ? _availableDates.first
              : currentSelected);
      emit(_buildLoadedState(resolvedDate));
    } catch (_) {
      if (!hasCache) {
        emit(
          CalendarError(
            message:
                'Failed to load calendar. Please check your connection and try again.',
          ),
        );
      }
    }
  }

  Future<void> _onRefreshCalendarEvents(
    RefreshCalendarEventsEvent event,
    Emitter<CalendarState> emit,
  ) async {
    try {
      final fresh = await calendarRepo.fetchAllEvents();
      _indexEvents(fresh);
      final currentSelected = state is CalendarLoaded
          ? (state as CalendarLoaded).selectedDate
          : (_availableDates.isNotEmpty
              ? _availableDates.first
              : DateTime.now());
      final resolvedDate = _availableDates.contains(currentSelected)
          ? currentSelected
          : (_availableDates.isNotEmpty
              ? _availableDates.first
              : currentSelected);
      emit(_buildLoadedState(resolvedDate));
    } catch (_) {
      if (state is! CalendarLoaded) {
        emit(
          CalendarError(
            message:
                'Failed to refresh schedule. Please check your connection and try again.',
          ),
        );
      }
    }
  }

  void _onSelectDate(SelectDateEvent event, Emitter<CalendarState> emit) {
    if (state is CalendarLoaded) {
      emit(_buildLoadedState(event.date));
    }
  }
}

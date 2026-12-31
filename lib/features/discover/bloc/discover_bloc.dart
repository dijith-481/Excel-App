import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:excelapp2025/features/discover/bloc/discover_event.dart';
import 'package:excelapp2025/features/discover/bloc/discover_state.dart';
import 'package:excelapp2025/features/discover/data/repository/event_repo.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';

class DiscoverBloc extends Bloc<DiscoverEvent, DiscoverState> {
  final EventRepo eventRepo;
  List<EventModel> _allEvents = [];

  DiscoverBloc({required this.eventRepo}) : super(DiscoverInitial()) {
    on<LoadEventsEvent>(_onLoadEvents);
    on<RefreshEventsEvent>(_onRefreshEvents);
    on<FilterEventsByCategoryEvent>(_onFilterEvents);
    on<SearchEventsEvent>(_onSearchEvents);
  }

  Future<void> _onLoadEvents(
    LoadEventsEvent event,
    Emitter<DiscoverState> emit,
  ) async {
    // 1. Stale-while-revalidate: emit cached events immediately (0ms spinner).
    final cached = await eventRepo.getCachedEvents();
    final hasCached = cached != null && cached.isNotEmpty;
    if (hasCached) {
      _allEvents = cached;
      emit(DiscoverLoaded(events: _allEvents, filteredEvents: _allEvents));
    } else if (_allEvents.isEmpty) {
      emit(DiscoverLoading());
    }

    // 2. Revalidate silently in the background (skip redundant rapid re-fetches).
    if (hasCached && !eventRepo.isCacheStale()) {
      return;
    }

    try {
      final fresh = await eventRepo.fetchEvents();
      _allEvents = fresh;
      emit(DiscoverLoaded(events: _allEvents, filteredEvents: _allEvents));
    } catch (e) {
      // Keep displaying stale cached data if offline; only error if nothing cached.
      if (!hasCached && _allEvents.isEmpty) {
        emit(
          DiscoverError(
            message:
                'Failed to load events. Please check your connection and try again.',
          ),
        );
      }
    }
  }

  Future<void> _onRefreshEvents(
    RefreshEventsEvent event,
    Emitter<DiscoverState> emit,
  ) async {
    try {
      final fresh = await eventRepo.fetchEvents();
      _allEvents = fresh;
      emit(DiscoverLoaded(events: _allEvents, filteredEvents: _allEvents));
    } catch (e) {
      if (_allEvents.isEmpty) {
        emit(
          DiscoverError(
            message:
                'Failed to refresh events. Please check your connection and try again.',
          ),
        );
      }
    }
  }

  void _onFilterEvents(
    FilterEventsByCategoryEvent event,
    Emitter<DiscoverState> emit,
  ) {
    if (state is DiscoverLoaded) {
      final rawFilter = event.category.toLowerCase().trim();
      final normFilter = rawFilter.replaceAll('-', '_').replaceAll(' ', '_');
      List<EventModel> filtered = _allEvents;

      if (event.type.toLowerCase() == 'events') {
        filtered = filtered
            .where((e) => e.eventType.toLowerCase() != 'competition')
            .toList();
      } else if (event.type.toLowerCase() == 'competitions') {
        filtered = filtered
            .where((e) => e.eventType.toLowerCase() == 'competition')
            .toList();
      }

      if (normFilter != 'all' && normFilter.isNotEmpty) {
        filtered = filtered.where((e) {
          final cat = e.category.toLowerCase().trim();
          final type = e.eventType.toLowerCase().trim();
          if (normFilter == 'gen_tech' || normFilter == 'general_tech') {
            return cat == 'general_tech' || cat == 'gen_tech';
          }
          if (normFilter == 'workshops' || normFilter == 'workshop') {
            return type == 'workshop';
          }
          if (normFilter == 'talks' || normFilter == 'talk') {
            return type == 'talk';
          }
          if (normFilter == 'conferences' || normFilter == 'conference') {
            return type == 'conference';
          }
          return cat == normFilter || type == normFilter;
        }).toList();
      }

      emit(DiscoverLoaded(events: _allEvents, filteredEvents: filtered));
    }
  }

  void _onSearchEvents(SearchEventsEvent event, Emitter<DiscoverState> emit) {
    if (state is DiscoverLoaded) {
      final currentState = state as DiscoverLoaded;
      if (event.query.isEmpty) {
        emit(DiscoverLoaded(events: _allEvents, filteredEvents: _allEvents));
      } else {
        final filtered = currentState.events
            .where(
              (e) =>
                  e.name.toLowerCase().contains(event.query.toLowerCase()) ||
                  e.about.toLowerCase().contains(event.query.toLowerCase()),
            )
            .toList();
        emit(DiscoverLoaded(events: _allEvents, filteredEvents: filtered));
      }
    }
  }
}

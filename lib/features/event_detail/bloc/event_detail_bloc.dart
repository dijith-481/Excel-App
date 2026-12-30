import 'package:excelapp2025/features/event_detail/bloc/event_detail_event.dart';
import 'package:excelapp2025/features/event_detail/bloc/event_detail_state.dart';
import 'package:excelapp2025/features/event_detail/data/repository/event_detail_repo.dart';
import 'package:excelapp2025/features/event_detail/data/repository/registration_repo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EventDetailBloc extends Bloc<EventDetailEvent, EventDetailState> {
  final EventDetailRepo eventDetailRepo;
  final RegistrationRepo registrationRepo;

  EventDetailBloc({
    required this.eventDetailRepo,
    RegistrationRepo? registrationRepo,
  })  : registrationRepo = registrationRepo ?? RegistrationRepo(),
        super(EventDetailInitial()) {
    on<LoadEventDetailEvent>(_onLoadEventDetail);
    on<RegisterForEventEvent>(_onRegisterForEvent);
  }

  Future<void> _onLoadEventDetail(
    LoadEventDetailEvent event,
    Emitter<EventDetailState> emit,
  ) async {
    final cached = EventDetailRepo.getCachedSync(event.eventId);
    if (cached != null) {
      emit(EventDetailLoaded(cached));
      if (!EventDetailRepo.isCacheStale(event.eventId)) return;
    } else {
      emit(EventDetailLoading());
    }

    try {
      final eventDetail = await eventDetailRepo.fetchEventDetail(event.eventId);
      emit(EventDetailLoaded(eventDetail));
    } catch (_) {
      if (cached == null) {
        emit(
          EventDetailError(
            'Failed to load event details. Please check your connection and try again.',
          ),
        );
      }
    }
  }

  Future<void> _onRegisterForEvent(
    RegisterForEventEvent event,
    Emitter<EventDetailState> emit,
  ) async {
    final currentState = state;
    if (currentState is! EventDetailLoaded) return;

    final eventDetail = currentState.event;
    emit(RegistrationLoading(eventDetail));

    try {
      final path = eventDetail.eventType.toLowerCase() == 'competition'
          ? 'competitions'
          : 'events';

      emit(
        RegistrationSuccess(
          event: eventDetail,
          registrationLink: event.registrationLink.trim().isNotEmpty
              ? event.registrationLink.trim()
              : 'https://excelmec.org/$path/${eventDetail.id}',
        ),
      );
    } catch (_) {
      emit(
        RegistrationFailed(
          event: eventDetail,
          message:
              'Registration failed. Please check your connection and try again.',
        ),
      );
    }
  }
}

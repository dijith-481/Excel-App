import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'welcome_event.dart';
part 'welcome_state.dart';

class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> {
  WelcomeBloc() : super(WelcomeInitial()) {
    on<GetStartedButtonClickedEvent>(handleGetStartedButtonClickedEvent);
  }

  Future<void> handleGetStartedButtonClickedEvent(
    GetStartedButtonClickedEvent event,
    Emitter<WelcomeState> emit,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasSeenOnboarding', true);
    } catch (_) {}
    emit(WelcomeNavigateToHomeActionState());
  }
}

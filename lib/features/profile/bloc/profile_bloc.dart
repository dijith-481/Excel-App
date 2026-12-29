import 'dart:async';
import 'dart:developer';

import 'package:excelapp2025/core/api/routes/api_routes.dart';
import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/core/api/services/auth_service.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/home/view/home_content.dart';
import 'package:excelapp2025/features/profile/data/models/profile_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repository/fetch_reg_events.dart';

part 'profile_event.dart';
part 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc() : super(ProfileInitial()) {
    on<LoadProfileData>(_onLoadProfileData);
    on<LoginProfileRoutine>(_onLoginProfileRoutine);
    on<LogoutProfileRoutine>(_onLogoutProfileRoutine);
    on<DebugPreviewLoginEvent>(_onDebugPreviewLogin);
    on<DebugTokenLoginEvent>(_onDebugTokenLogin);
  }

  Future<void> _onDebugTokenLogin(
    DebugTokenLoginEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (!kDebugMode) return;
    final token = event.jwt.trim();
    if (token.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt', token);
    if (event.refreshToken.trim().isNotEmpty) {
      await prefs.setString('refreshToken', event.refreshToken.trim());
    }
    await prefs.setBool('isLogged', true);
    emit(ProfileSignedIn());
  }

  Future<void> _onDebugPreviewLogin(
    DebugPreviewLoginEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (!kDebugMode) return;
    final preview = ProfileModel(
      id: 2026042,
      name: 'Dijith Dinesh',
      email: 'dijithdinesh481@gmail.com',
      role: 'User',
      picture: '',
      institutionId: 1,
      institutionName: 'Govt. Model Engineering College, Kochi',
      gender: 'Prefer not to say',
      mobileNumber: '+91 98765 43210',
      categoryId: 1,
    );
    preview.registeredEvents = debugPreviewUpcomingEvents().take(4).toList();
    emit(ProfileLoaded(preview));
  }

  Future<void> _onLoadProfileData(
    LoadProfileData event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());
    try {
      String token = await AuthService.getToken();
      if (token == '') {
        emit(ProfileSignedOut());
        return;
      }
      dynamic response = await ApiService.get(
        ApiRoutes.profile,
        headers: ApiService.authHeaders(token),
        baseUrl: ApiService.accountsBaseUrl,
      );

      response['institutionName'] =
          await ApiService.get(
            ApiRoutes.collegeList,
            headers: ApiService.authHeaders(token),
            baseUrl: ApiService.accountsBaseUrl,
          ).then((colleges) {
            final college = colleges.firstWhere(
              (college) => college['id'] == response['institutionId'],
              orElse: () => null,
            );
            return college != null ? college['name'] : 'Unknown';
          });

      if (response['institutionName'] == 'Unknown') {
        response['institutionName'] =
            await ApiService.get(
              ApiRoutes.schoolList,
              headers: ApiService.authHeaders(token),
              baseUrl: ApiService.accountsBaseUrl,
            ).then((colleges) {
              final college = colleges.firstWhere(
                (college) => college['id'] == response['institutionId'],
                orElse: () => null,
              );
              return college != null ? college['name'] : 'Unknown';
            });
      }

      final profileModel = ProfileModel.fromJson(response);

      List<EventModel> registeredEvents =
          await FetchRegisteredEvents.returnRegisteredEvents();

      profileModel.registeredEvents = registeredEvents;

      emit(ProfileLoaded(profileModel));
    } catch (e) {
      emit(
        ProfileError(
          'Failed to load profile. Please check your connection and try again.',
        ),
      );
    }
  }

  Future<void> _onLoginProfileRoutine(
    LoginProfileRoutine event,
    Emitter<ProfileState> emit,
  ) async {
    emit(LoginStartedState());
    try {
      await AuthService.login();
      emit(ProfileSignedIn());
    } catch (e) {
      log('LoginProfileRoutine failed: $e', name: 'ProfileBloc');
      emit(ProfileError('Login failed: $e'));
    }
  }

  Future<void> _onLogoutProfileRoutine(
    LogoutProfileRoutine event,
    Emitter<ProfileState> emit,
  ) async {
    emit(LogoutStartedState());
    try {
      await AuthService.logout();
    } catch (_) {
      // Allow debug preview sessions to sign out cleanly.
    }
    emit(ProfileSignedOut());
  }
}

part of 'profile_bloc.dart';

sealed class ProfileEvent {}

class LoadProfileData extends ProfileEvent {}

class LoginProfileRoutine extends ProfileEvent {}

class LogoutProfileRoutine extends ProfileEvent {}

/// Debug-only preview login so the full signed-in UI (`You`, QR pass,
/// Registered chips) can be tested without the team's Firebase SHA-1 key.
class DebugPreviewLoginEvent extends ProfileEvent {}

/// Debug-only real backend login using an existing Excel Accounts JWT
/// (copied from the web app / `localhost:3000` or `/api/Auth/login`).
class DebugTokenLoginEvent extends ProfileEvent {
  final String jwt;
  final String refreshToken;

  DebugTokenLoginEvent({required this.jwt, this.refreshToken = ''});
}

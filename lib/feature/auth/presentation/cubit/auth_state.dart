import 'package:masjid_core/error/failure.dart';

abstract class AuthState {}

class AuthInitialState extends AuthState {}

// ─── Login ───────────────────────────────────────────────
class LoginLoadingState extends AuthState {}

class LoginSuccessState extends AuthState {}

/// The wait the server asked for is over.
class LoginReadyState extends AuthState {}

class LoginFailureState extends AuthState {
  final Failure failure;

  /// The server asked us to wait before trying again.
  final bool coolingDown;
  LoginFailureState({required this.failure, this.coolingDown = false});
}

// ─── Me ──────────────────────────────────────────────────
class GetMeLoadingState extends AuthState {}

class GetMeSuccessState extends AuthState {}

class GetMeFailureState extends AuthState {
  final Failure failure;
  GetMeFailureState({required this.failure});
}

// ─── Logout ──────────────────────────────────────────────
class LogoutLoadingState extends AuthState {}

class LogoutSuccessState extends AuthState {}

/// Still signed in: some saves could not be sent.
class LogoutUnsentState extends AuthState {}

// ─── Password Visibility ─────────────────────────────────
class TogglePasswordVisibilityState extends AuthState {
  final bool isVisible;
  TogglePasswordVisibilityState({required this.isVisible});
}

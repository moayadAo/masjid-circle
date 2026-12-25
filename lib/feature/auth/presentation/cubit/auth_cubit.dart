import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthService authService;
  final SubmitCooldown _cooldown = SubmitCooldown();

  bool _isPasswordVisible = false;
  bool get isPasswordVisible => _isPasswordVisible;

  AuthCubit({required this.authService}) : super(AuthInitialState());

  // ─── Login ───────────────────────────────────────────────
  Future<void> login({
    required String username,
    required String password,
    String? deviceName,
  }) async {
    if (state is LoginLoadingState || _cooldown.active) return;
    emit(LoginLoadingState());

    final result = await authService.login(
      username: username,
      password: password,
      deviceName: deviceName,
    );

    await result.fold(
      (failure) async {
        _cooldown.onFailure(failure, () {
          if (!isClosed) emit(LoginReadyState());
        });
        emit(
          LoginFailureState(failure: failure, coolingDown: _cooldown.active),
        );
      },
      (authData) async {
        await UserSession.start(
          token: authData.token,
          userId: authData.user.id,
          name: authData.user.name,
          access: authData.access,
        );
        emit(LoginSuccessState());
      },
    );
  }

  // ─── Get Current User ────────────────────────────────────
  Future<void> getMe() async {
    emit(GetMeLoadingState());

    final result = await authService.getMe();

    // An ended session is cleared by the network layer, not here.
    await result.fold(
      (failure) async {
        // Forget the old permissions, or the router would let the user back in.
        if (failure is ForbiddenFailure && failure.blocksApp) {
          await UserSession.setAccess(AccessContext.none);
        }
        emit(GetMeFailureState(failure: failure));
      },
      (me) async {
        await UserSession.refresh(
          userId: me.user.id,
          name: me.user.name,
          access: me.access,
        );
        emit(GetMeSuccessState());
      },
    );
  }

  // ─── Logout ──────────────────────────────────────────────
  Future<void> logout() async {
    emit(LogoutLoadingState());

    final result = await authService.logout();

    await result.fold(
      (failure) async {
        // The server already forgot this session: nothing left to end.
        if (failure is SessionExpiredFailure) {
          await UserSession.clear();
          emit(LogoutSuccessState());
        } else {
          emit(LogoutFailureState(errMessage: failure.message));
        }
      },
      (_) async {
        await UserSession.clear();
        emit(LogoutSuccessState());
      },
    );
  }

  // ─── UI Helpers ──────────────────────────────────────────
  void togglePasswordVisibility() {
    _isPasswordVisible = !_isPasswordVisible;
    emit(TogglePasswordVisibilityState(isVisible: _isPasswordVisible));
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

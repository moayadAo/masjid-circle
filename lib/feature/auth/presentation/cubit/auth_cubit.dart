import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/feature/notifications/data/push/push_registration.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/submit_cooldown.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthService authService;
  final SyncEngine engine;
  final PushRegistration push;
  static const _idlePatience = Duration(seconds: 5);

  final SubmitCooldown _cooldown = SubmitCooldown();

  bool _isPasswordVisible = false;
  bool get isPasswordVisible => _isPasswordVisible;

  AuthCubit({
    required this.authService,
    required this.engine,
    required this.push,
  }) : super(AuthInitialState());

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
  /// Ends the session on this phone, with or without the server: a teacher
  /// handing the phone over has to be able to leave without a connection.
  ///
  /// With [syncFirst] it stays signed in when something could not be sent.
  Future<void> logout({bool syncFirst = false}) async {
    if (state is LogoutLoadingState) return;
    emit(LogoutLoadingState());

    if (syncFirst) {
      await engine.sync();
      final unsent = await engine.unsent();
      if (unsent > 0) {
        emit(LogoutUnsentState());
        return;
      }
    }

    // Asked now: a session the server already ended is cleared by its answer.
    final userId = UserSession.userId;
    await push.remove();
    await authService.logout();
    // An answer still on its way would write to the database being deleted.
    await engine.idle().timeout(_idlePatience, onTimeout: () {});
    await UserSession.clear();
    if (userId != null) await engine.store.wipe(userId);
    emit(LogoutSuccessState());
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

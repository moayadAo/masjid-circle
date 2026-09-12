import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/storage/hive_boxes.dart';
import 'package:masjid/core/storage/hive_helper.dart';
import 'package:masjid/core/storage/hive_key.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthService authService;
  final HiveHelper hiveHelper;

  bool _isPasswordVisible = false;
  bool get isPasswordVisible => _isPasswordVisible;
  Future<String?> get role async =>
      await hiveHelper.getData(HiveBoxes.appBox, HiveKey.userRole) as String?;

  AuthCubit({required this.authService, required this.hiveHelper})
    : super(AuthInitialState());

  // ─── get Cycle Id ───────────────────────────────────────
  Future<int> get cycleId async =>
      await hiveHelper.getData(HiveBoxes.appBox, HiveKey.cycleId);

  static String normalizeRole(List<String> roles) {
    final normalized = roles.map((role) => role.toLowerCase()).toList();

    if (normalized.any((role) => role.contains('assistant'))) {
      return 'assistant';
    }

    if (normalized.any((role) => role.contains('examiner'))) {
      return 'examiner';
    }

    return 'main';
  }

  // ─── Login ───────────────────────────────────────────────
  Future<void> login({
    required String username,
    required String password,
    String? deviceName,
  }) async {
    emit(LoginLoadingState());

    final result = await authService.login(
      username: username,
      password: password,
      deviceName: deviceName,
    );

    result.fold(
      (errMessage) => emit(LoginFailureState(errMessage: errMessage)),
      (authData) async {
        final role = normalizeRole(authData.roles);

        await hiveHelper.saveData(HiveBoxes.appBox, HiveKey.token, authData.token);
        await hiveHelper.saveData(HiveBoxes.appBox, HiveKey.cycleId, authData.activeCycle!.id);
        await hiveHelper.saveData(HiveBoxes.appBox, HiveKey.userRole, role);
        emit(LoginSuccessState(authData: authData));
      },
    );
  }

  // ─── Get Current User ────────────────────────────────────
  Future<void> getMe() async {
    emit(GetMeLoadingState());

    final result = await authService.getMe();

    result.fold(
      (errMessage) async {
        final shouldClearSession = errMessage.contains('تسجيل الدخول') ||
            errMessage.contains('غير مصرح') ||
            errMessage.contains('انتهت الجلسة') ||
            errMessage.contains('جلسة') ||
            errMessage.contains('token') ||
            errMessage.toLowerCase().contains('unauthorized');

        if (shouldClearSession) {
          await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.token);
          await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.userRole);
          await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.cycleId);
        }

        emit(GetMeFailureState(errMessage: errMessage));
      },
      (meData) async {
        final role = normalizeRole(meData.roles);

        await hiveHelper.saveData(HiveBoxes.appBox, HiveKey.cycleId, meData.activeCycle!.id);
        await hiveHelper.saveData(HiveBoxes.appBox, HiveKey.userRole, role);
        emit(GetMeSuccessState(meData: meData));
      },
    );
  }

  // ─── Logout ──────────────────────────────────────────────
  Future<void> logout() async {
    emit(LogoutLoadingState());

    final result = await authService.logout();

    result.fold(
      (errMessage) => emit(LogoutFailureState(errMessage: errMessage)),
      (_) async {
        await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.token);
        await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.userRole);
        await hiveHelper.deleteData(HiveBoxes.appBox, HiveKey.cycleId);
        emit(LogoutSuccessState());
      },
    );
  }

  // ─── UI Helpers ──────────────────────────────────────────
  void togglePasswordVisibility() {
    _isPasswordVisible = !_isPasswordVisible;
    emit(TogglePasswordVisibilityState(isVisible: _isPasswordVisible));
  }
}

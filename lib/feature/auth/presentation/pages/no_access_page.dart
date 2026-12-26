import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/feature/auth/widgets/logout_confirm_dialog.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';

/// For an account that signed in but may not use any screen.
class NoAccessPage extends StatelessWidget {
  const NoAccessPage({super.key, this.message});

  /// The server's reason, when it gave one.
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: BlocConsumer<AuthCubit, AuthState>(
                listener: (context, state) {
                  if (state is GetMeSuccessState) {
                    final home = RouteAccess.homeFor(UserSession.access);
                    if (home != Routes.noAccess) {
                      context.go(home);
                    } else {
                      AppToast.info(context, 'لم تتغيّر صلاحيات حسابك بعد');
                    }
                  } else if (state is GetMeFailureState &&
                      state.failure is! SessionExpiredFailure) {
                    AppToast.error(context, state.failure.message);
                  }
                },
                builder: (context, state) {
                  final checking = state is GetMeLoadingState;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 72,
                        color: context.colors.mutedForeground,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        message ?? 'لا توجد صلاحيات للتطبيق، راجع الإدارة',
                        textAlign: TextAlign.center,
                        style: AppTextStyle.bodyLg(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ElevatedButton.icon(
                        onPressed: checking
                            ? null
                            : () => context.read<AuthCubit>().getMe(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(
                          checking ? 'جارٍ التحقق...' : 'التحقق من جديد',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        onPressed: () => showLogoutConfirmDialog(context),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('تسجيل الخروج'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

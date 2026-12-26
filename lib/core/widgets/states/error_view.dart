import 'package:go_router/go_router.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/core/widgets/states/state_message.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

/// Why something could not be shown, and what helps against that.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, required this.onRetry});

  final Failure failure;

  /// Not offered where asking again changes nothing, like a missing right.
  final VoidCallback onRetry;

  static ({IconData icon, String? title, bool retry}) _of(Failure failure) =>
      switch (failure) {
        OfflineFailure() => (
          icon: Icons.cloud_off_outlined,
          title: 'لا يوجد اتصال بالإنترنت',
          retry: true,
        ),
        TimeoutFailure() => (
          icon: Icons.wifi_tethering_error_rounded,
          title: 'الاتصال ضعيف',
          retry: true,
        ),
        ForbiddenFailure() => (
          icon: Icons.lock_outline_rounded,
          title: 'هذه الصفحة غير متاحة لك',
          retry: false,
        ),
        SessionExpiredFailure() => (
          icon: Icons.logout_rounded,
          title: null,
          retry: false,
        ),
        NotFoundFailure() => (
          icon: Icons.search_off_rounded,
          title: null,
          retry: false,
        ),
        RateLimitedFailure() => (
          icon: Icons.hourglass_empty_rounded,
          title: null,
          retry: true,
        ),
        ValidationFailure() || ConflictFailure() => (
          icon: Icons.info_outline_rounded,
          title: null,
          retry: true,
        ),
        ServerFailure() => (
          icon: Icons.error_outline_rounded,
          title: 'تعذّر عرض البيانات',
          retry: true,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (:icon, :title, :retry) = _of(failure);
    final router = GoRouter.maybeOf(context);
    // The title already says that there is no connection.
    final message = failure is OfflineFailure
        ? 'تحقق من الشبكة ثم أعد المحاولة.'
        : failure.message;
    return StateMessage(
      icon: icon,
      iconColor: context.colors.dangerStrong,
      iconBackground: context.colors.dangerSurface,
      title: title ?? message,
      message: title == null ? null : message,
      actions: [
        if (retry)
          AppButton(
            label: 'إعادة المحاولة',
            icon: Icons.refresh_rounded,
            expand: false,
            onPressed: onRetry,
          ),
        if (failure is ServerFailure &&
            router != null &&
            RouteAccess.hasBugReports(UserSession.access))
          AppButton.secondary(
            label: 'إبلاغ عن المشكلة',
            expand: false,
            onPressed: () =>
                router.push(Routes.newBugReport, extra: failure.errorCode),
          ),
      ],
    );
  }
}

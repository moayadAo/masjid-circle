import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/design_app/app_toast/app_toast.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

/// Shows why something failed. When the server broke, it offers to report it.
void showFailure(BuildContext context, Failure failure) {
  final router = GoRouter.maybeOf(context);
  final canReport =
      failure is ServerFailure &&
      router != null &&
      RouteAccess.hasBugReports(UserSession.access);
  AppToast.error(
    context,
    failure.message,
    action: canReport
        ? (
            label: 'إبلاغ',
            onPressed: () =>
                router.push(Routes.newBugReport, extra: failure.errorCode),
          )
        : null,
  );
}

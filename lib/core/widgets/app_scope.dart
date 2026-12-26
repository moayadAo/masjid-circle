import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/offline_notice.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/widgets/core_scope.dart';

/// Tells the shared widgets how this app reports a problem and how old its
/// copy of the data is.
class AppScope extends StatelessWidget {
  const AppScope({super.key, required this.child});

  final Widget child;

  static VoidCallback? _reportAction(BuildContext context, String? errorCode) {
    final router = GoRouter.maybeOf(context);
    if (router == null || !RouteAccess.hasBugReports(UserSession.access)) {
      return null;
    }
    return () => router.push(Routes.newBugReport, extra: errorCode);
  }

  static Widget _offlineNotice(BuildContext context) => const OfflineNotice();

  @override
  Widget build(BuildContext context) => CoreScope(
    reportAction: _reportAction,
    offlineNotice: _offlineNotice,
    child: child,
  );
}

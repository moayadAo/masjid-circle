import 'package:flutter/widgets.dart';
import 'package:masjid/core/design_app/app_toast/app_toast.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/network/session_coordinator.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/routing/app_router.dart';

/// Connects the [SessionCoordinator] to the app's router and toasts.
class SessionGuard extends StatefulWidget {
  const SessionGuard({super.key, required this.child});

  final Widget child;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  late final SessionCoordinator _coordinator = SessionCoordinator(
    events: getIt<SessionEvents>(),
    authService: getIt<AuthService>(),
    currentRoute: () => AppRouter.router.state.fullPath,
    go: (location, {extra}) => AppRouter.router.go(location, extra: extra),
    showMessage: (message) {
      final overlay = AppRouter.navigatorKey.currentState?.overlay;
      if (overlay != null) AppToast.warningOn(overlay, message);
    },
  );

  @override
  void initState() {
    super.initState();
    _coordinator.start();
  }

  @override
  void dispose() {
    _coordinator.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

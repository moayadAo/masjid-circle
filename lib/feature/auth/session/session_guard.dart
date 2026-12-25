import 'package:flutter/widgets.dart';
import 'package:masjid/core/design_app/app_toast/app_toast.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/session/session_coordinator.dart';
import 'package:masjid/routing/app_router.dart';

/// Connects the session to the app: the [SessionCoordinator] to its router and
/// toasts, and the [SyncEngine] to sign-in and to the app coming back.
class SessionGuard extends StatefulWidget {
  const SessionGuard({super.key, required this.child});

  final Widget child;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  final SyncEngine _engine = getIt<SyncEngine>();
  late final AppLifecycleListener _lifecycle;

  late final SessionCoordinator _coordinator = SessionCoordinator(
    events: getIt<SessionEvents>(),
    authService: getIt<AuthService>(),
    currentRoute: () => AppRouter.router.state.fullPath,
    go: AppRouter.router.go,
    showMessage: (message) {
      final overlay = AppRouter.navigatorKey.currentState?.overlay;
      if (overlay != null) AppToast.warningOn(overlay, message);
    },
  );

  @override
  void initState() {
    super.initState();
    _coordinator.start();
    _lifecycle = AppLifecycleListener(onResume: _engine.resume);
    // Changes at sign-in, at sign-out, and when permissions change.
    UserSession.accessListenable.addListener(_engine.resume);
    _engine.resume();
  }

  @override
  void dispose() {
    UserSession.accessListenable.removeListener(_engine.resume);
    _lifecycle.dispose();
    _coordinator.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

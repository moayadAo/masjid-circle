import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masjid/core/design_app/app_toast/app_toast.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/session/session_coordinator.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/routing/app_router.dart';

/// Connects the session to the app: the [SessionCoordinator] to its router and
/// toasts, and what waits to be sent to sign-in, to the app coming back and to
/// the connection.
class SessionGuard extends StatefulWidget {
  const SessionGuard({super.key, required this.child});

  final Widget child;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  final SyncEngine _engine = getIt<SyncEngine>();
  late final AppLifecycleListener _lifecycle;
  late SyncStatus _lastStatus = _engine.status.value;

  late final SessionCoordinator _coordinator = SessionCoordinator(
    events: getIt<SessionEvents>(),
    authService: getIt<AuthService>(),
    currentRoute: () => AppRouter.router.state.fullPath,
    go: AppRouter.router.go,
    showMessage: (message) => _toast(AppToast.warningOn, message),
  );

  void _toast(void Function(OverlayState, String) show, String message) {
    final overlay = AppRouter.navigatorKey.currentState?.overlay;
    if (overlay != null) show(overlay, message);
  }

  void _resume() {
    unawaited(_engine.resume());
    unawaited(_sendBugReport());
  }

  void _onStatus() {
    final before = _lastStatus;
    final now = _lastStatus = _engine.status.value;
    final cameBack = now.online && !before.online;
    if (cameBack || now.updatedAt != before.updatedAt) {
      unawaited(_sendBugReport());
    }
  }

  Future<void> _sendBugReport() async {
    final sent = await getIt<BugReportsRepository>().sendWaiting();
    if (sent == null || !mounted) return;
    _toast(
      AppToast.successOn,
      'أُرسل بلاغك المؤجل، ورقمه ${ltr(sent.reference)}.',
    );
  }

  @override
  void initState() {
    super.initState();
    _coordinator.start();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    // Changes at sign-in, at sign-out, and when permissions change.
    UserSession.accessListenable.addListener(_resume);
    _engine.status.addListener(_onStatus);
    _resume();
  }

  @override
  void dispose() {
    UserSession.accessListenable.removeListener(_resume);
    _engine.status.removeListener(_onStatus);
    _lifecycle.dispose();
    _coordinator.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

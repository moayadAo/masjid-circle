import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/session/session_coordinator.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/push/push_opener.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_core/push/push_source.dart';

/// Connects the session to the app: the [SessionCoordinator] to its router and
/// toasts, what waits to be sent to sign-in, to the app coming back and to the
/// connection, and the phone's notifications to all of them.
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
    currentRoute: () => AppRouter.currentRoute,
    go: AppRouter.router.go,
    showMessage: (message) => _toast(AppToast.warningOn, message),
  );

  void _toast(void Function(OverlayState, String) show, String message) {
    final overlay = AppRouter.navigatorKey.currentState?.overlay;
    if (overlay != null) show(overlay, message);
  }

  final _notifications = getIt<NotificationsRepository>();
  final _push = getIt<PushRegistration>();
  late final _opener = PushOpener(
    mayOpen: () => switch (AppRouter.currentRoute) {
      null || Routes.splash => null,
      Routes.login || Routes.noAccess => false,
      _ => true,
    },
    open: (message) => AppRouter.openNotified(
      NotificationTarget.ofPush(message).locationFor(UserSession.access) ??
          Routes.notifications,
    ),
  );
  late final List<StreamSubscription<PushMessage>> _pushes = [
    _push.source.opened.listen(_opener.onOpened),
    _push.source.received.listen(_onPush),
  ];

  void _resume() {
    unawaited(_engine.resume());
    unawaited(_sendBugReport());
    unawaited(_push.update());
    _updateBell();
  }

  void _updateBell() {
    if (!UserSession.isSignedIn) return _notifications.clear();
    if (RouteAccess.hasInbox(UserSession.access)) {
      unawaited(_notifications.refreshUnread());
    }
  }

  void _onPush(PushMessage message) {
    if (!UserSession.isSignedIn) return;
    _updateBell();
    final title = message.title;
    if (title == null) return;
    _toast(
      (overlay, text) => AppToast.infoOn(
        overlay,
        text,
        action: (label: 'فتح', onPressed: () => _opener.onOpened(message)),
      ),
      title,
    );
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
    AppRouter.router.routerDelegate.addListener(_opener.retry);
    _pushes;
    _resume();
  }

  @override
  void dispose() {
    UserSession.accessListenable.removeListener(_resume);
    _engine.status.removeListener(_onStatus);
    AppRouter.router.routerDelegate.removeListener(_opener.retry);
    for (final subscription in _pushes) {
      unawaited(subscription.cancel());
    }
    _lifecycle.dispose();
    _coordinator.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

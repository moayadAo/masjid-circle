import 'dart:async';

import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

/// The one place that reacts to 401 and 403 for the whole app.
///
/// - 401: the session is over, go to login.
/// - 403: the session stays. Permissions may have changed, so ask for them
///   again and leave the screen only if it is no longer allowed.
class SessionCoordinator {
  SessionCoordinator({
    required this.events,
    required this.authService,
    required this.currentRoute,
    required this.go,
    required this.showMessage,
  });

  final SessionEvents events;
  final AuthService authService;

  /// Pattern of the open screen, like `/my-circles/:circleId`.
  final String? Function() currentRoute;
  final void Function(String location, {Object? extra}) go;
  final void Function(String message) showMessage;

  StreamSubscription<SessionEvent>? _subscription;
  bool _refreshing = false;

  void start() {
    _subscription ??= events.stream.listen(_onEvent);
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _onEvent(SessionEvent event) async {
    switch (event) {
      case SessionExpired():
        showMessage(const SessionExpiredFailure().message);
        go(Routes.login);
      case AccessDenied(:final failure) when failure.blocksApp:
        await _blockApp(failure);
      case AccessDenied():
        await _refreshAccess();
    }
  }

  Future<void> _refreshAccess() async {
    // Several calls of one screen can be refused together: ask once.
    if (_refreshing) return;
    _refreshing = true;
    try {
      final token = UserSession.token;
      final result = await authService.getMe();
      // The user signed out, or someone else signed in, meanwhile.
      if (token == null || UserSession.token != token) return;

      await result.fold(
        (failure) async {
          if (failure is ForbiddenFailure && failure.blocksApp) {
            await _blockApp(failure);
          }
        },
        (me) async {
          await UserSession.refresh(
            userId: me.user.id,
            name: me.user.name,
            access: me.access,
          );
          if (!RouteAccess.allows(currentRoute(), me.access)) {
            go(RouteAccess.homeFor(me.access));
          }
        },
      );
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _blockApp(ForbiddenFailure failure) async {
    await UserSession.setAccess(AccessContext.none);
    go(Routes.noAccess, extra: failure.message);
  }
}

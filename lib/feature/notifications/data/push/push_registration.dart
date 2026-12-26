import 'dart:async';

import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/feature/notifications/data/push/push_source.dart';
import 'package:masjid/routing/route_access.dart';

/// Tells the server whose phone this is, so that nobody gets the notifications
/// of the person who used it before.
class PushRegistration {
  PushRegistration({required this.source, required this.repository}) {
    _tokens = source.tokenChanges.listen(_register);
  }

  final PushSource source;
  final NotificationsRepository repository;

  /// A phone without a connection must not wait long to sign out.
  static const _patience = Duration(seconds: 5);

  late final StreamSubscription<String> _tokens;

  /// What the server was told, and in which session.
  ({String session, String token})? _known;

  /// The session this phone may have an address for.
  String? _session;

  /// The session that is being left: it must not be registered again.
  String? _left;
  Future<void> _last = Future.value();

  /// Call after sign-in and sign-out, and when the app returns: it catches up
  /// on whatever did not work before.
  Future<void> update() => _last = _last.then((_) => _update());

  Future<void> _update() async {
    final session = UserSession.token;
    if (session == null) {
      // The session ended by itself, so the server cannot be asked any more.
      if (_session != null) await _forget();
      return;
    }
    if (session == _left || _known?.session == session) return;
    _session = session;
    final token = await source.token();
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    final session = UserSession.token;
    if (session == null ||
        session == _left ||
        !RouteAccess.hasInbox(UserSession.access) ||
        _known == (session: session, token: token)) {
      return;
    }
    final result = await repository.addDevice(token);
    if (result.isRight() && session == UserSession.token && session != _left) {
      _known = (session: session, token: token);
    }
  }

  /// Call while still signed in.
  Future<void> remove() async {
    final token = _known?.token;
    _left = UserSession.token;
    await Future.wait([
      if (token != null) repository.removeDevice(token),
      _forget(),
    ]).timeout(_patience, onTimeout: () => const []);
  }

  Future<void> _forget() {
    _known = null;
    _session = null;
    return source.forgetToken();
  }

  Future<void> dispose() => _tokens.cancel();
}

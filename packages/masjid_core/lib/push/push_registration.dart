import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/push/push_source.dart';

/// Who is signed in, and how the server is told about this phone.
abstract interface class PushAccount {
  /// Null when nobody is signed in. Another sign-in is another session.
  String? get session;

  /// Whether this user has notifications at all.
  bool get wantsPush;

  Future<Either<Failure, Unit>> addDevice(String token);
  Future<Either<Failure, Unit>> removeDevice(String token);
}

/// Tells the server whose phone this is, so that nobody gets the notifications
/// of the person who used it before.
class PushRegistration {
  PushRegistration({required this.source, required this.account}) {
    _tokens = source.tokenChanges.listen(_register);
  }

  final PushSource source;
  final PushAccount account;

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
    final session = account.session;
    if (session == null) {
      // The session ended by itself, so the server cannot be asked any more.
      if (_session != null) await _forget();
      return;
    }
    if (session == _left || _known?.session == session) return;
    // Asked of those who have something to hear about, and of nobody else.
    if (!account.wantsPush) return;
    _session = session;
    final token = await source.token();
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    final session = account.session;
    if (session == null ||
        session == _left ||
        !account.wantsPush ||
        _known == (session: session, token: token)) {
      return;
    }
    final result = await account.addDevice(token);
    if (result.isRight() && session == account.session && session != _left) {
      _known = (session: session, token: token);
    }
  }

  /// Call while still signed in.
  Future<void> remove() async {
    final token = _known?.token;
    _left = account.session;
    await Future.wait([
      if (token != null) account.removeDevice(token),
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

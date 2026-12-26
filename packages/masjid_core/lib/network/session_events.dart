import 'dart:async';

import 'package:masjid_core/error/failure.dart';

sealed class SessionEvent {}

/// The server no longer accepts the token.
class SessionExpired extends SessionEvent {}

/// The server refused an action. The session is still valid.
class AccessDenied extends SessionEvent {
  AccessDenied(this.failure);
  final ForbiddenFailure failure;
}

/// How the network layer tells the app about 401 and 403 without knowing
/// about navigation.
class SessionEvents {
  final _controller = StreamController<SessionEvent>.broadcast();

  Stream<SessionEvent> get stream => _controller.stream;

  void add(SessionEvent event) => _controller.add(event);
}

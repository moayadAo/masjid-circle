import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/push/push_source.dart';
import 'package:masjid/routing/routes.dart';

/// Leads from a pressed notification to its screen, once the app is ready:
/// a press can also be what started it.
class PushOpener {
  PushOpener({required this.currentRoute, required this.open});

  /// Pattern of the open screen, or null while there is none.
  final String? Function() currentRoute;
  final void Function(String location) open;

  PushMessage? _waiting;

  void onOpened(PushMessage message) {
    _waiting = message;
    retry();
  }

  /// Call whenever another screen opens.
  void retry() {
    final message = _waiting;
    final route = currentRoute();
    if (message == null || route == null || route == Routes.splash) return;
    _waiting = null;
    // Whoever signs in next may be someone else.
    if (route == Routes.login || route == Routes.noAccess) return;
    open(
      message.target?.locationFor(UserSession.access) ?? Routes.notifications,
    );
  }
}

import 'package:masjid_core/push/push_source.dart';

/// Leads from a pressed notification to its screen, once the app is ready:
/// a press can also be what started it.
class PushOpener {
  PushOpener({required this.mayOpen, required this.open});

  /// Null while it is too early to say, false when nobody is signed in.
  final bool? Function() mayOpen;
  final void Function(PushMessage message) open;

  PushMessage? _waiting;

  void onOpened(PushMessage message) {
    _waiting = message;
    retry();
  }

  /// Call whenever another screen opens.
  void retry() {
    final message = _waiting;
    if (message == null) return;
    final may = mayOpen();
    if (may == null) return;
    // Whoever signs in next may be someone else.
    _waiting = null;
    if (may) open(message);
  }
}

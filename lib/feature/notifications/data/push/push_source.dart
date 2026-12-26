import 'package:flutter/foundation.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';

/// A notification that reached the phone itself.
///
/// It says where to go and nothing more: the inbox is what counts, because a
/// push can get lost.
@immutable
class PushMessage {
  const PushMessage({this.title, this.target});

  /// [data] holds text only. A summary of several has no student.
  factory PushMessage.of({
    String? title,
    Map<String, dynamic> data = const {},
  }) {
    final studentId = int.tryParse('${data['student_id']}');
    return PushMessage(
      title: title,
      target: studentId == null
          ? null
          : NotificationTarget(
              kind: NotificationKind.parse(data['kind']),
              studentId: studentId,
            ),
    );
  }

  final String? title;

  /// Null leads to the inbox.
  final NotificationTarget? target;
}

/// The service that brings notifications to the phone.
abstract interface class PushSource {
  /// The address of this phone. Null without the user's permission, which is
  /// asked for once.
  Future<String?> token();

  /// The service gave this phone another address.
  Stream<String> get tokenChanges;

  /// Makes the address useless, also when the server could not be told.
  Future<void> forgetToken();

  /// Came while the app is open. The phone does not show it by itself.
  Stream<PushMessage> get received;

  /// The user pressed it, the one that started the app included.
  Stream<PushMessage> get opened;
}

/// A build without push settings. The inbox works all the same.
class NoPush implements PushSource {
  const NoPush();

  @override
  Future<String?> token() async => null;
  @override
  Stream<String> get tokenChanges => const Stream.empty();
  @override
  Future<void> forgetToken() async {}
  @override
  Stream<PushMessage> get received => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
}

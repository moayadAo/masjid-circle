import 'package:flutter/foundation.dart';

/// A notification that reached the phone itself.
///
/// It says where to go and nothing more: the inbox is what counts, because a
/// push can get lost.
@immutable
class PushMessage {
  const PushMessage({this.title, this.data = const {}});

  final String? title;

  /// Text only, as the server sent it. Each app reads its own target from it.
  final Map<String, dynamic> data;

  Object? get kind => data['kind'];

  /// The number under [key], or null when there is none. A summary of several
  /// has no student.
  int? id(String key) => int.tryParse('${data[key]}');
}

/// The service that brings notifications to the phone.
abstract interface class PushSource {
  /// The address of this phone. Null without the user's permission, which is
  /// asked for once.
  Future<String?> token();

  /// Whether the phone shows our notifications. Null when nobody was asked
  /// yet, or when this build has none.
  Future<bool?> allowed();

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
  Future<bool?> allowed() async => null;
  @override
  Stream<String> get tokenChanges => const Stream.empty();
  @override
  Future<void> forgetToken() async {}
  @override
  Stream<PushMessage> get received => const Stream.empty();
  @override
  Stream<PushMessage> get opened => const Stream.empty();
}

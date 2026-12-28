import 'package:flutter/foundation.dart';

/// Where this build gets its notifications from: the app's entry in Firebase.
///
/// Set with the server's address, see `env/staging.example.json`. These values
/// are in every installed app, so they are not secret. The key that can *send*
/// is, and stays on the server.
@immutable
class PushEnv {
  const PushEnv({
    required this.projectId,
    required this.senderId,
    required this.apiKey,
    required this.appId,
  });

  final String projectId;
  final String senderId;
  final String apiKey;
  final String appId;

  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');

  /// Android reads the same names in `android/app/build.gradle.kts`.
  static const _android = PushEnv(
    projectId: _projectId,
    senderId: _senderId,
    apiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
  );
  static const _ios = PushEnv(
    projectId: _projectId,
    senderId: _senderId,
    apiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
  );

  bool get isComplete =>
      [projectId, senderId, apiKey, appId].every((v) => v.isNotEmpty);

  /// Null when this build has no push notifications.
  static PushEnv? get current {
    final env = switch (defaultTargetPlatform) {
      TargetPlatform.android => _android,
      TargetPlatform.iOS => _ios,
      _ => null,
    };
    return env != null && env.isComplete ? env : null;
  }
}

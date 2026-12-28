import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:masjid_core/push/push_env.dart';
import 'package:masjid_core/push/push_source.dart';

// The server sends to an FCM token. What replaces the token here is another
// kind of address: `register()` gives an installation id, and turning it on
// turns the token off. Change this together with the server's FcmPushSender.
// ignore_for_file: deprecated_member_use

/// Firebase Cloud Messaging. The only file that knows it.
class FirebasePush implements PushSource {
  FirebasePush._(this._messaging);

  final FirebaseMessaging _messaging;

  /// Without settings, or on a phone without Google's services, the app goes
  /// on without push.
  static Future<PushSource> connect(PushEnv? env) async {
    if (env == null) return const NoPush();
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: env.apiKey,
          appId: env.appId,
          messagingSenderId: env.senderId,
          projectId: env.projectId,
        ),
      );
      return FirebasePush._(FirebaseMessaging.instance);
    } catch (_) {
      return const NoPush();
    }
  }

  @override
  Future<String?> token() async {
    try {
      final settings = await _messaging.requestPermission();
      return settings.authorizationStatus == AuthorizationStatus.denied
          ? null
          : await _messaging.getToken();
    } on FirebaseException {
      // No connection, or the phone cannot. Asked again when the app returns.
      return null;
    }
  }

  @override
  Future<bool?> allowed() async {
    try {
      final settings = await _messaging.getNotificationSettings();
      return switch (settings.authorizationStatus) {
        AuthorizationStatus.denied => false,
        AuthorizationStatus.notDetermined => null,
        _ => true,
      };
    } on FirebaseException {
      return null;
    }
  }

  @override
  Stream<String> get tokenChanges => _messaging.onTokenRefresh;

  @override
  Future<void> forgetToken() async {
    try {
      await _messaging.deleteToken();
    } on FirebaseException {
      // The server moves this phone to whoever signs in next.
    }
  }

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(_read);

  @override
  Stream<PushMessage> get opened async* {
    final first = await _messaging.getInitialMessage();
    if (first != null) yield _read(first);
    yield* FirebaseMessaging.onMessageOpenedApp.map(_read);
  }

  static PushMessage _read(RemoteMessage message) =>
      PushMessage(title: message.notification?.title, data: message.data);
}

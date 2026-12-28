import 'dart:async';

import 'package:masjid_core/push/push_source.dart';

/// Firebase, as far as an app sees it. No permission unless a test gives it.
class FakePush implements PushSource {
  String? address;
  int forgotten = 0;

  /// Switched off in the settings of the phone.
  bool silenced = false;

  /// How often the user was asked, one way or another.
  int asked = 0;
  final tokens = StreamController<String>.broadcast();
  final arriving = StreamController<PushMessage>.broadcast();
  final pressed = StreamController<PushMessage>.broadcast();

  @override
  Future<String?> token() async {
    asked++;
    return address;
  }

  @override
  Future<bool?> allowed() async => silenced ? false : null;
  @override
  Stream<String> get tokenChanges => tokens.stream;
  @override
  Future<void> forgetToken() async => forgotten++;
  @override
  Stream<PushMessage> get received => arriving.stream;
  @override
  Stream<PushMessage> get opened => pressed.stream;
}

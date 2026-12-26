import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:masjid_core/network/api/api_session.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';

/// Who is signed in. Tells the router and the list of children when that
/// changes.
class GuardianSession extends ChangeNotifier implements ApiSession {
  GuardianSession({required this.settings, required this.vault});

  static const box = 'parents';
  static const _guardianKey = 'guardian';

  final HiveHelper settings;
  final TokenStore vault;

  String? _token;
  Guardian? _guardian;
  String? _blockedBecause;

  @override
  String? get token => _token;
  Guardian? get guardian => _guardian;
  bool get isSignedIn => _token != null;

  /// What the server says when the mosque stopped this account.
  String? get blockedBecause => _blockedBecause;

  Future<void> init() async {
    final saved = await settings.getData<String>(box, _guardianKey);
    // iOS keeps its vault when the app is deleted. A token without the rest of
    // the session belongs to an earlier installation.
    if (saved == null) return vault.delete();
    _token = await vault.read();
    if (_token == null) return;
    _guardian = Guardian.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> start({
    required String token,
    required Guardian guardian,
  }) async {
    await vault.write(token);
    _token = token;
    await refresh(guardian);
  }

  /// The newest answer about the account: it works.
  Future<void> refresh(Guardian guardian) async {
    await settings.saveData(box, _guardianKey, jsonEncode(guardian.toJson()));
    _guardian = guardian;
    _blockedBecause = null;
    notifyListeners();
  }

  void block(String message) {
    if (!isSignedIn || _blockedBecause == message) return;
    _blockedBecause = message;
    notifyListeners();
  }

  @override
  Future<void> end() async {
    // Memory first: a request fired while the disk is busy must not reuse it.
    _token = null;
    _guardian = null;
    _blockedBecause = null;
    await vault.delete();
    await settings.deleteData(box, _guardianKey);
    notifyListeners();
  }
}

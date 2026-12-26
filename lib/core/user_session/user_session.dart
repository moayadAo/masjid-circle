import 'package:flutter/foundation.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/storage/hive_boxes.dart';
import 'package:masjid/core/storage/hive_key.dart';
import 'package:masjid_core/network/api/api_session.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';

/// The signed-in user: token, name and what they may do.
///
/// The only place that reads or writes this data. Values stay in memory after
/// [init], so screens can read them without waiting.
class UserSession {
  const UserSession._();

  static String? _token;
  static int? _userId;
  static String? _name;
  static final _access = ValueNotifier<AccessContext>(AccessContext.none);

  static HiveHelper get _hive => getIt<HiveHelper>();
  static TokenStore get _vault => getIt<TokenStore>();

  static String? get token => _token;
  static bool get isSignedIn => _token != null;
  static int? get userId => _userId;
  static String? get name => _name;

  static AccessContext get access => _access.value;
  static ValueListenable<AccessContext> get accessListenable => _access;

  static bool can(String ability) => access.can(ability);
  static bool hasFeature(String feature) => access.hasFeature(feature);
  static int? get cycleId => access.cycleId;

  static Future<void> init() async {
    _userId = await _read<int>(HiveKey.userId);
    _token = await _storedToken();
    _name = await _read<String>(HiveKey.userName);
    _access.value = AccessContext.decode(await _read<String>(HiveKey.access));
  }

  static Future<String?> _storedToken() async {
    // Versions up to 1.6 kept the token beside the settings.
    final old = await _read<String>(HiveKey.token);
    if (old != null) {
      await _hive.deleteData(HiveBoxes.appBox, HiveKey.token);
      if (old.trim().isNotEmpty) {
        await _vault.write(old);
        return old;
      }
    }
    // iOS keeps its vault when the app is deleted. Without the rest of the
    // session, a token found there belongs to an earlier installation.
    if (_userId == null) {
      await _vault.delete();
      return null;
    }
    return _vault.read();
  }

  static Future<void> start({
    required String token,
    required int userId,
    required String name,
    required AccessContext access,
  }) async {
    _token = token;
    await _vault.write(token);
    await refresh(userId: userId, name: name, access: access);
  }

  /// Stores the newest answer of `/auth/me`.
  static Future<void> refresh({
    required int userId,
    required String name,
    required AccessContext access,
  }) async {
    _userId = userId;
    _name = name;
    await _hive.saveData(HiveBoxes.appBox, HiveKey.userId, userId);
    await _hive.saveData(HiveBoxes.appBox, HiveKey.userName, name);
    await setAccess(access);
  }

  static Future<void> setAccess(AccessContext access) async {
    await _hive.saveData(HiveBoxes.appBox, HiveKey.access, access.encode());
    _access.value = access;
  }

  static Future<void> clear() async {
    // Memory first: a request fired while the disk is busy must not reuse it.
    _token = null;
    _userId = null;
    _name = null;
    _access.value = AccessContext.none;
    await _vault.delete();
    for (final key in HiveKey.session) {
      await _hive.deleteData(HiveBoxes.appBox, key);
    }
  }

  static Future<T?> _read<T>(String key) async {
    final value = await _hive.getData<dynamic>(HiveBoxes.appBox, key);
    return value is T ? value : null;
  }
}

/// [UserSession] as the network layer sees it.
class UserApiSession implements ApiSession {
  const UserApiSession();

  @override
  String? get token => UserSession.token;

  @override
  Future<void> end() => UserSession.clear();
}

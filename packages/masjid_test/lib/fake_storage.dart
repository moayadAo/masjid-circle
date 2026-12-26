import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';

/// Session storage kept in memory.
class FakeHive extends HiveHelper {
  final Map<String, Object?> values = {};

  @override
  Future<void> saveData<T>(String boxName, String key, T value) async =>
      values[key] = value;

  @override
  Future<T?> getData<T>(String boxName, String key) async => values[key] as T?;

  @override
  Future<void> deleteData(String boxName, String key) async =>
      values.remove(key);
}

class FakeTokens implements TokenStore {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> delete() async => token = null;
}

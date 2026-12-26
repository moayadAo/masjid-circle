import 'package:hive_flutter/hive_flutter.dart';

/// Small settings and the session. Lists and pending saves belong in the
/// local database, not here.
class HiveHelper {
  Future<Box<dynamic>> _box(String name) async =>
      Hive.isBoxOpen(name) ? Hive.box<dynamic>(name) : Hive.openBox(name);

  Future<void> saveData<T>(String boxName, String key, T value) async =>
      (await _box(boxName)).put(key, value);

  Future<T?> getData<T>(String boxName, String key) async =>
      (await _box(boxName)).get(key) as T?;

  Future<void> deleteData(String boxName, String key) async =>
      (await _box(boxName)).delete(key);
}

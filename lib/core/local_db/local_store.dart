import 'package:masjid/core/local_db/app_database.dart';

/// Hands out the database of whoever is signed in.
class LocalStore {
  LocalStore({
    required this.currentUserId,
    required this.open,
    required this.deleteFile,
  });

  final int? Function() currentUserId;
  final AppDatabase Function(int userId) open;
  final Future<void> Function(int userId) deleteFile;

  AppDatabase? _db;
  int? _userId;
  Future<void> _closing = Future.value();

  /// Null when nobody is signed in.
  AppDatabase? get db {
    final userId = currentUserId();
    if (userId != _userId) {
      final previous = _db;
      _db = null;
      _userId = userId;
      if (previous != null) _closing = previous.close();
    }
    if (userId == null) return null;
    return _db ??= open(userId);
  }

  /// Removes everything [userId] keeps on this phone. Call it once they are
  /// signed out, so that no screen opens the database again.
  Future<void> wipe(int userId) async {
    if (_userId == userId) await close();
    await _closing;
    await deleteFile(userId);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _userId = null;
  }
}

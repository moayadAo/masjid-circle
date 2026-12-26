import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:path_provider/path_provider.dart';

String _name(int userId) => 'masjid_user_$userId';

AppDatabase openUserDatabase(int userId) => AppDatabase(
  driftDatabase(
    name: _name(userId),
    native: const DriftNativeOptions(
      // Support files are private to the app and not shown to the user.
      databaseDirectory: getApplicationSupportDirectory,
    ),
  ),
);

Future<void> deleteUserDatabase(int userId) async {
  final directory = await getApplicationSupportDirectory();
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final file = File('${directory.path}/${_name(userId)}.sqlite$suffix');
    if (await file.exists()) await file.delete();
  }
}

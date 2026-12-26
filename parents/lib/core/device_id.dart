import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:uuid/uuid.dart';

/// Tells this phone from others behind the same network, so that a neighbour's
/// wrong codes do not lock this one out. Says nothing about the phone itself.
Future<String> deviceId(HiveHelper settings) async {
  const key = 'device_id';
  final saved = await settings.getData<String>(GuardianSession.box, key);
  if (saved != null) return saved;
  final id = const Uuid().v4();
  await settings.saveData(GuardianSession.box, key, id);
  return id;
}

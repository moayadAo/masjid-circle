import 'dart:convert';

import 'package:masjid/core/error/failure.dart';
import 'package:uuid/uuid.dart';

/// The identity of one save, so that repeating it never saves twice.
///
/// Retrying the same input reuses the key. Changing the input makes a new one:
/// after a timeout the first save may already be stored, and sending different
/// data under its key would silently return the old record.
class SubmissionKey {
  SubmissionKey({String Function()? generate})
    : _generate = generate ?? const Uuid().v4;

  final String Function() _generate;
  String? _key;
  String? _input;

  String keyFor(Map<String, dynamic> input) {
    final encoded = jsonEncode(input);
    if (_key == null || _input != encoded) {
      _key = _generate();
      _input = encoded;
    }
    return _key!;
  }

  /// Call after a success, so the next save is a new one.
  void clear() {
    _key = null;
    _input = null;
  }

  void onFailure(Failure failure) {
    const unusable = {'idempotency_key_reused', 'client_uuid_conflict'};
    if (unusable.contains(failure.errorCode)) clear();
  }
}

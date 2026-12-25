import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/sync/sync_op.dart';

/// What became of a save while its form was still open.
sealed class SaveOutcome {
  const SaveOutcome();

  /// The refusal in one text, for a screen that has no fields to put it under.
  /// Null when there is none, or when it is announced as a toast already.
  String? get refusalMessage => switch (this) {
    SaveRefused(:final failure) when failure.toast == null => failure.message,
    _ => null,
  };
}

/// The server has it. [results] holds its answer for each op, in order.
class SaveApplied extends SaveOutcome {
  const SaveApplied(this.results);
  final List<Map<String, dynamic>> results;

  /// Students the server left out, for example because they changed circle.
  int get skippedRecords => results.fold(
    0,
    (sum, r) => sum + ((r['rejected_records'] as List?)?.length ?? 0),
  );
}

/// Kept on the phone. It is sent when the connection is back.
class SaveQueued extends SaveOutcome {
  const SaveQueued();
}

/// The server said no, and the save was taken back out of the queue.
class SaveRefused extends SaveOutcome {
  const SaveRefused(this.reason, this.failure);
  final RefusalReason reason;
  final Failure failure;
}

/// Someone else changed the same record. It waits in the sync centre.
class SaveConflicted extends SaveOutcome {
  const SaveConflicted(this.message);
  final String? message;
}

/// The server's refusal in the form screens already know how to show.
Failure refusalFailure(String? message, Map<String, dynamic>? result) {
  final errors = result?['errors'];
  return ValidationFailure(message, {
    if (errors is Map)
      for (final e in errors.entries)
        '${e.key}': (e.value as List).whereType<String>().toList(),
  });
}

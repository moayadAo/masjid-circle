import 'package:drift/drift.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/sync_op.dart';

/// Stores what the server said about one op, on the op and on its record.
///
/// Returns the op's new state.
Future<OpState> storeResult(
  AppDatabase db,
  OutboxOp op,
  Map<String, dynamic> result, {
  required DateTime now,
}) async {
  final state = switch (result['status']) {
    'applied' || 'duplicate' => OpState.applied,
    'conflict' => OpState.conflict,
    'rejected' => OpState.rejected,
    // An answer this version does not know: ask again later.
    _ => OpState.pending,
  };
  if (state == OpState.pending) {
    await db.returnToQueue([op], countAttempt: true);
    return state;
  }

  await db.finish(
    op,
    state: state,
    now: now,
    reason: result['reason'] as String?,
    message: result['message'] as String?,
    result: result,
  );

  if (state != OpState.rejected) {
    switch (op.type) {
      case OpType.attendanceOpen:
        await _sessionOpened(db, op, result);
      case OpType.attendanceRecords:
        await _recordsSaved(db, op, result);
      case OpType.recitationCreate || OpType.recitationUpdate:
        if (state == OpState.applied) await _recitationSaved(db, op, result);
      case OpType.recitationDelete:
        await (db.delete(
          db.recitations,
        )..where((r) => r.localId.equals(op.entityId))).go();
      case OpType.juzExamCreate:
        break;
    }
  }
  return state;
}

Future<void> _sessionOpened(
  AppDatabase db,
  OutboxOp op,
  Map<String, dynamic> result,
) => _setServerId(db, op.entityId, result['server_id'] as int?);

Future<void> _setServerId(AppDatabase db, String localId, int? serverId) =>
    (db.update(db.sessions)..where((s) => s.localId.equals(localId))).write(
      SessionsCompanion(serverId: Value.absentIfNull(serverId)),
    );

Future<void> _recordsSaved(
  AppDatabase db,
  OutboxOp op,
  Map<String, dynamic> result,
) async {
  await _setServerId(db, op.entityId, result['server_id'] as int?);
  final saved = (result['server_state'] as Map?)?['records'] as List? ?? [];
  for (final record in saved.cast<Map<String, dynamic>>()) {
    await (db.update(db.attendanceRecords)..where(
          (r) =>
              r.sessionId.equals(op.entityId) &
              r.studentId.equals(record['student_id'] as int),
        ))
        .write(
          AttendanceRecordsCompanion(
            baseUpdatedAt: Value(record['updated_at'] as String?),
          ),
        );
  }
}

Future<void> _recitationSaved(
  AppDatabase db,
  OutboxOp op,
  Map<String, dynamic> result,
) async {
  final saved = result['server_state'] as Map<String, dynamic>?;
  // A newer edit is still waiting: keep showing that one, and base it on the
  // version just saved, or the server would take it for a conflict.
  final newer = [
    for (final o in await db.openOpsOf(op.entityId))
      if (o.seq > op.seq) o,
  ];
  if (saved?['updated_at'] case final String version) {
    for (final edit in newer) {
      if (edit.type == OpType.recitationUpdate) {
        await db.setPayload(edit, {
          ...edit.payload,
          'base_updated_at': version,
        });
      }
    }
  }
  final before = await (db.select(
    db.recitations,
  )..where((r) => r.localId.equals(op.entityId))).getSingleOrNull();
  await (db.update(
    db.recitations,
  )..where((r) => r.localId.equals(op.entityId))).write(
    RecitationsCompanion(
      serverId: Value.absentIfNull(result['server_id'] as int?),
      data: Value.absentIfNull(
        newer.isNotEmpty || saved == null
            ? null
            : {'teacher_id': before?.data['teacher_id'], ...saved},
      ),
      recitedAt: Value.absentIfNull(
        newer.isNotEmpty ? null : saved?['recited_at'] as String?,
      ),
    ),
  );
}

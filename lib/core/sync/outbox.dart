import 'package:drift/drift.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:uuid/uuid.dart';

/// [ops] as the teacher thinks of them. Saving a new session is one save, but
/// two ops: the opening and the marks. Only the one with news is kept.
List<OutboxOp> asSaves(List<OutboxOp> ops) => [
  for (final op in ops)
    if (!ops.any((other) => _speaksFor(other, op))) op,
];

bool _speaksFor(OutboxOp other, OutboxOp op) {
  if (other.entityId != op.entityId || other.seq == op.seq) return false;
  return switch (op.type) {
    OpType.attendanceOpen =>
      other.type == OpType.attendanceRecords && !op.state.needsAttention,
    OpType.attendanceRecords =>
      other.type == OpType.attendanceOpen && other.state.needsAttention,
    _ => false,
  };
}

/// The queue of saves in one user's database.
extension OutboxQueue on AppDatabase {
  /// Adds [ops] in order. Call it in the same transaction that writes the
  /// local rows, so neither exists without the other.
  Future<List<String>> enqueue(
    List<NewOp> ops, {
    required DateTime now,
    String Function()? newId,
  }) async {
    final generate = newId ?? const Uuid().v4;
    final ids = <String>[];
    for (final op in ops) {
      final id = generate();
      await into(outbox).insert(
        OutboxCompanion.insert(
          opId: id,
          type: op.type,
          entityId: op.entityId,
          payload: op.payload,
          circleName: Value(op.circleName),
          studentName: Value(op.studentName),
          createdAt: op.createdAt ?? now,
        ),
      );
      ids.add(id);
    }
    return ids;
  }

  /// The next ops to send, oldest first.
  ///
  /// Leaves out changes to a record whose creation was refused: the server
  /// does not know that record yet.
  Future<List<OutboxOp>> nextBatch(int limit) async {
    final refused = await (select(
      outbox,
    )..where((o) => o.state.equalsValue(OpState.rejected))).get();
    final missing = {
      for (final op in refused)
        if (op.type.creates) op.entityId,
    };
    return (select(outbox)
          ..where(
            (o) =>
                o.state.equalsValue(OpState.pending) &
                o.entityId.isNotIn(missing),
          )
          ..orderBy([(o) => OrderingTerm.asc(o.seq)])
          ..limit(limit))
        .get();
  }

  Future<void> markSending(List<OutboxOp> ops) => _setState(
    ops.map((o) => o.seq),
    const OutboxCompanion(state: Value(OpState.sending)),
  );

  /// Back in the queue after a request that did not get an answer.
  Future<void> returnToQueue(
    Iterable<OutboxOp> ops, {
    required bool countAttempt,
  }) => transaction(() async {
    for (final op in ops) {
      await _setState(
        [op.seq],
        OutboxCompanion(
          state: const Value(OpState.pending),
          attempts: Value(op.attempts + (countAttempt ? 1 : 0)),
        ),
      );
    }
  });

  /// Ops caught mid-request when the app was closed. Sending them again is
  /// safe: the server recognises the op id.
  Future<void> recoverInterrupted() =>
      (update(outbox)..where((o) => o.state.equalsValue(OpState.sending)))
          .write(const OutboxCompanion(state: Value(OpState.pending)));

  Future<void> finish(
    OutboxOp op, {
    required OpState state,
    required DateTime now,
    String? reason,
    String? message,
    Map<String, dynamic>? result,
  }) => _setState(
    [op.seq],
    OutboxCompanion(
      state: Value(state),
      reason: Value(reason),
      message: Value(message),
      result: Value(result),
      finishedAt: Value(now),
    ),
  );

  Future<void> setPayload(OutboxOp op, Map<String, dynamic> payload) =>
      _setState([op.seq], OutboxCompanion(payload: Value(payload)));

  Future<List<OutboxOp>> opsById(Iterable<String> opIds) =>
      (select(outbox)
            ..where((o) => o.opId.isIn(opIds))
            ..orderBy([(o) => OrderingTerm.asc(o.seq)]))
          .get();

  Future<List<OutboxOp>> openOpsOf(String entityId) =>
      (select(outbox)
            ..where(
              (o) =>
                  o.entityId.equals(entityId) &
                  o.state.equalsValue(OpState.applied).not(),
            )
            ..orderBy([(o) => OrderingTerm.asc(o.seq)]))
          .get();

  /// Sends everything refused about one record again, with the same op ids.
  Future<void> retryEntity(String entityId) =>
      (update(outbox)..where(
            (o) =>
                o.entityId.equals(entityId) &
                o.state.equalsValue(OpState.rejected),
          ))
          .write(
            const OutboxCompanion(
              state: Value(OpState.pending),
              reason: Value(null),
              message: Value(null),
              result: Value(null),
              finishedAt: Value(null),
            ),
          );

  Future<void> removeOpsOf(String entityId) =>
      (delete(outbox)..where((o) => o.entityId.equals(entityId))).go();

  Future<void> removeOps(Iterable<int> seqs) =>
      (delete(outbox)..where((o) => o.seq.isIn(seqs))).go();

  /// Undoes [removeOps].
  Future<void> putBack(Iterable<OutboxOp> ops) async {
    for (final op in ops) {
      await into(outbox).insert(op);
    }
  }

  /// Keeps the last [keep] finished ops for the «تمت» list.
  Future<void> pruneApplied({int keep = 50}) async {
    final old =
        await (select(outbox)
              ..where((o) => o.state.equalsValue(OpState.applied))
              ..orderBy([(o) => OrderingTerm.desc(o.seq)])
              ..limit(-1, offset: keep))
            .get();
    if (old.isNotEmpty) await removeOps(old.map((o) => o.seq));
  }

  /// Every op not finished yet, by the record it is about.
  Future<Map<String, List<OutboxOp>>> openOps() async {
    final ops = await (select(
      outbox,
    )..where((o) => o.state.equalsValue(OpState.applied).not())).get();
    final byEntity = <String, List<OutboxOp>>{};
    for (final op in ops) {
      (byEntity[op.entityId] ??= []).add(op);
    }
    return byEntity;
  }

  Stream<List<OutboxOp>> watchOutbox() =>
      (select(outbox)..orderBy([(o) => OrderingTerm.asc(o.seq)])).watch();

  Future<int> lastSeq() async =>
      (await (select(outbox)
                ..orderBy([(o) => OrderingTerm.desc(o.seq)])
                ..limit(1))
              .getSingleOrNull())
          ?.seq ??
      0;

  /// Records saved after op number [seq], whatever became of them.
  Future<Set<String>> entitiesSince(int seq) async => {
    for (final op in await (select(
      outbox,
    )..where((o) => o.seq.isBiggerThanValue(seq))).get())
      op.entityId,
  };

  /// The records the server does not have in their latest form.
  Future<Set<String>> unsyncedEntities() async {
    final query = selectOnly(outbox, distinct: true)
      ..addColumns([outbox.entityId])
      ..where(outbox.state.equalsValue(OpState.applied).not());
    return (await query.get()).map((r) => r.read(outbox.entityId)!).toSet();
  }

  Future<void> _setState(Iterable<int> seqs, OutboxCompanion change) =>
      (update(outbox)..where((o) => o.seq.isIn(seqs))).write(change);
}

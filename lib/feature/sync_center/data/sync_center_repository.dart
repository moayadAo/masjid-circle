import 'package:drift/drift.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_op.dart';

/// What the teacher can do with saves that did not go through.
class SyncCenterRepository {
  SyncCenterRepository({required this.engine});

  final SyncEngine engine;

  AppDatabase? get _db => engine.store.db;

  Stream<List<OutboxOp>> watch() =>
      _db?.watchOutbox() ?? const Stream<List<OutboxOp>>.empty();

  Future<void> syncNow() async {
    await engine.sync();
    await engine.refresh();
  }

  /// Sends a refused save again, with everything that depends on it.
  Future<void> retry(OutboxOp op) async {
    await _db?.retryEntity(op.entityId);
    await engine.sync();
  }

  /// Gives a save up. The server's version, if there is one, comes back.
  Future<void> discard(OutboxOp op) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      final others = (await db.openOpsOf(
        op.entityId,
      )).where((o) => o.seq != op.seq);
      if (op.type.creates || others.isEmpty) {
        await db.removeOpsOf(op.entityId);
        await (db.delete(
          db.sessions,
        )..where((s) => s.localId.equals(op.entityId))).go();
        await (db.delete(
          db.recitations,
        )..where((r) => r.localId.equals(op.entityId))).go();
      } else {
        await db.removeOps([op.seq]);
      }
      await forgetSnapshotVersion(db);
    });
    await engine.refresh();
  }

  /// «اعتماد قيمتي»
  Future<void> keepMine(OutboxOp op) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await db.removeOps([op.seq]);
      await db.enqueue([
        NewOp(
          type: op.type,
          entityId: op.entityId,
          circleName: op.circleName,
          studentName: op.studentName,
          payload: _forced(op),
        ),
      ], now: engine.now());
    });
    await engine.sync();
  }

  static Map<String, dynamic> _forced(OutboxOp op) {
    if (op.type != OpType.attendanceRecords) {
      return {...op.payload, 'force': true};
    }
    // The other marks are saved already. Sending them again could undo a
    // change made since.
    final disputed = {for (final c in conflictsOf(op)) c['student_id']};
    return {
      ...op.payload,
      'records': [
        for (final r in (op.payload['records'] as List).cast<Map>())
          if (disputed.contains(r['student_id'])) {...r, 'force': true},
      ],
    };
  }

  /// «اعتماد قيمة الخادم»
  Future<void> keepServer(OutboxOp op) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await db.removeOps([op.seq]);
      if (op.type == OpType.attendanceRecords) {
        for (final conflict in conflictsOf(op)) {
          final server = conflict['server'] as Map<String, dynamic>;
          await (db.update(db.attendanceRecords)..where(
                (r) =>
                    r.sessionId.equals(op.entityId) &
                    r.studentId.equals(conflict['student_id'] as int),
              ))
              .write(
                AttendanceRecordsCompanion(
                  status: Value(server['status'] as String),
                  note: Value(server['note'] as String?),
                  baseUpdatedAt: Value(server['updated_at'] as String?),
                ),
              );
        }
        return;
      }
      final server = op.result?['server_state'] as Map<String, dynamic>?;
      if (server == null) return;
      final row = db.select(db.recitations)
        ..where((r) => r.localId.equals(op.entityId));
      final teacherId = (await row.getSingleOrNull())?.data['teacher_id'];
      await (db.update(
        db.recitations,
      )..where((r) => r.localId.equals(op.entityId))).write(
        RecitationsCompanion(
          data: Value({'teacher_id': teacherId, ...server}),
          recitedAt: Value(server['recited_at'] as String),
        ),
      );
    });
  }

  /// The disputed marks of an attendance save:
  /// `{student_id, server: {status, note, …}, client: {status, note}}`.
  static List<Map<String, dynamic>> conflictsOf(OutboxOp op) =>
      (op.result?['conflicts'] as List? ?? const [])
          .cast<Map<String, dynamic>>();

  /// Names for the students in [op], as far as this phone knows them.
  Future<Map<int, String>> studentNames() async {
    final db = _db;
    if (db == null) return const {};
    return {
      for (final s in await db.select(db.students).get()) s.id: s.fullName,
    };
  }
}

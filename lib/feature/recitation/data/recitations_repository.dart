import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/shared/models/pagination_model.dart';
import 'package:masjid/shared/models/recitation_model.dart';

/// Which recitations a list shows.
class RecitationsFilter {
  const RecitationsFilter.circle(int this.circleId, {this.from, this.to})
    : studentId = null;
  const RecitationsFilter.student(int this.studentId, {this.from, this.to})
    : circleId = null;

  final int? circleId;
  final int? studentId;

  /// `yyyy-MM-dd`, both days included.
  final String? from;
  final String? to;

  bool matches(LocalRecitation row) =>
      (circleId == null || row.circleId == circleId) &&
      (studentId == null || row.studentId == studentId) &&
      (from == null || row.recitedAt.compareTo(from!) >= 0) &&
      (to == null || row.recitedAt.compareTo(to!) <= 0);
}

class RecitationsRepository {
  RecitationsRepository({required this.api, required this.engine});

  final ApiConsumer api;
  final SyncEngine engine;

  AppDatabase? get _db => engine.store.db;

  Stream<void> get changes => engine.changes;

  // ── Reading ─────────────────────────────────────────────────────────────

  Future<Either<Failure, PaginatedResult<RecitationModel>>> page(
    RecitationsFilter filter, {
    int page = 1,
  }) async {
    try {
      final studentId = filter.studentId;
      final response = await api.get(
        studentId != null
            ? EndPoint.studentRecitations(studentId)
            : EndPoint.circleRecitations(filter.circleId!),
        queryParameter: {
          'page': page,
          'per_page': 15,
          'from_date': ?filter.from,
          'to_date': ?filter.to,
        },
      );
      final json = response as Map<String, dynamic>;
      return Right(
        PaginatedResult(
          items: [
            for (final item in json['data'] as List)
              RecitationModel.fromJson(item as Map<String, dynamic>),
          ],
          meta: PaginationMeta.of(json),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  /// What this phone has of the last two weeks, newest first. Null when there
  /// is no copy yet.
  Future<List<RecitationModel>?> local(RecitationsFilter filter) async {
    final db = _db;
    if (db == null || await db.readMeta(SnapshotMeta.updatedAt) == null) {
      return null;
    }
    return _localModels(db, filter, await db.openOps());
  }

  /// [server] with this phone's unsent changes: new ones on top, edited ones
  /// in place, deleted ones gone.
  Future<List<RecitationModel>> withUnsent(
    List<RecitationModel> server,
    RecitationsFilter filter,
  ) async {
    final db = _db;
    if (db == null) return server;
    final open = await db.openOps();
    if (open.isEmpty) return server;

    final mine = {
      for (final r in await _localModels(db, filter, open))
        if (r.sync != SyncMark.synced) r.localId: r,
    };
    final known = {for (final r in server) r.localId};
    return [
      for (final r in mine.values)
        if (!known.contains(r.localId)) r,
      for (final r in server)
        if (!_isDeleted(open[r.localId])) mine[r.localId] ?? r,
    ];
  }

  Future<List<RecitationModel>> _localModels(
    AppDatabase db,
    RecitationsFilter filter,
    Map<String, List<OutboxOp>> open,
  ) async {
    final rows =
        await (db.select(db.recitations)..orderBy([
              (r) => OrderingTerm.desc(r.recitedAt),
              (r) => OrderingTerm.desc(r.rowId),
            ]))
            .get();
    final names = {
      for (final s in await db.select(db.students).get()) s.id: s.fullName,
    };
    return [
      for (final row in rows)
        if (filter.matches(row) && !_isDeleted(open[row.localId]))
          RecitationModel.fromJson(
            {...row.data, 'id': row.serverId},
            localId: row.localId,
            studentName:
                names[row.studentId] ?? open[row.localId]?.first.studentName,
            teacherName: row.data['teacher_id'] == UserSession.userId
                ? UserSession.name
                : null,
            sync: SyncMark.of(open[row.localId] ?? const []),
          ),
    ];
  }

  static bool _isDeleted(List<OutboxOp>? ops) =>
      ops?.any((o) => o.type == OpType.recitationDelete && o.state.isWaiting) ??
      false;

  /// The circles the user teaches, where every recitation is theirs to correct.
  Future<Set<int>> taughtCircles() async {
    final db = _db;
    if (db == null) return const {};
    final circles = await (db.select(
      db.circles,
    )..where((c) => c.isHelper.equals(false))).get();
    return {for (final c in circles) c.id};
  }

  // ── Saving ──────────────────────────────────────────────────────────────

  /// Saves a new recitation. Calling again with the same [clientUuid] never
  /// adds a second one.
  ///
  /// [replaces] is a refused one the teacher has corrected. It is dropped once
  /// the new one is accepted or queued.
  Future<SaveOutcome> create(
    RecitationInput input, {
    required String clientUuid,
    String? studentName,
    String? replaces,
  }) async {
    final circleName = await _circleName(input.circleId);
    _Copy? replaced;
    return engine.save(
      [
        NewOp(
          type: OpType.recitationCreate,
          entityId: clientUuid,
          payload: {...input.toJson(), 'client_uuid': clientUuid},
          circleName: circleName,
          studentName: studentName,
        ),
      ],
      write: (db) async {
        if (replaces != null) {
          replaced = await _Copy.take(db, replaces);
        }
        await db
            .into(db.recitations)
            .insert(
              RecitationsCompanion.insert(
                localId: clientUuid,
                circleId: input.circleId,
                studentId: input.studentId,
                recitedAt: input.recitedAt,
                data: {...input.toJson(), 'teacher_id': UserSession.userId},
              ),
            );
      },
      undo: (db) async {
        await (db.delete(
          db.recitations,
        )..where((r) => r.localId.equals(clientUuid))).go();
        await replaced?.putBack(db);
      },
    );
  }

  /// Saves a change to a recitation, whether the server has it yet or not.
  Future<SaveOutcome> update(
    RecitationRef ref,
    RecitationInput input, {
    String? studentName,
  }) async {
    final circleName = await _circleName(input.circleId);
    LocalRecitation? before;
    var refused = const <OutboxOp>[];
    return engine.save(
      [
        NewOp(
          type: OpType.recitationUpdate,
          entityId: ref.localId,
          payload: {...ref.toPayload(), ...input.toEditJson()},
          circleName: circleName,
          studentName: studentName,
        ),
      ],
      write: (db) async {
        refused = await _dropRefusedEdits(db, ref.localId);
        before = await _row(db, ref.localId);
        await db
            .into(db.recitations)
            .insertOnConflictUpdate(
              RecitationsCompanion.insert(
                localId: ref.localId,
                serverId: Value(ref.serverId ?? before?.serverId),
                circleId: input.circleId,
                studentId: input.studentId,
                recitedAt: input.recitedAt,
                data: {
                  ...input.toJson(),
                  'teacher_id': before?.data['teacher_id'] ?? ref.teacherId,
                  'updated_at': ref.updatedAt,
                },
              ),
            );
      },
      undo: (db) async {
        final now = await _row(db, ref.localId);
        final old = before;
        await (db.delete(
          db.recitations,
        )..where((r) => r.localId.equals(ref.localId))).go();
        if (old != null) {
          // The server may have accepted the recitation itself meanwhile.
          await db
              .into(db.recitations)
              .insert(
                old.copyWith(serverId: Value(old.serverId ?? now?.serverId)),
              );
        }
        await db.putBack(refused);
      },
    );
  }

  Future<SaveOutcome> delete(RecitationModel recitation) async {
    final circleName = await _circleName(recitation.circleId);
    final ref = recitation.ref;
    var refused = const <OutboxOp>[];
    return engine.save(
      [
        NewOp(
          type: OpType.recitationDelete,
          entityId: ref.localId,
          payload: ref.toPayload(),
          circleName: circleName,
          studentName: recitation.studentName,
        ),
      ],
      // The row goes when the server agrees. Until then the lists hide it.
      write: (db) async => refused = await _dropRefusedEdits(db, ref.localId),
      undo: (db) => db.putBack(refused),
    );
  }

  /// Takes back refused edits of a recitation: a new one replaces them.
  Future<List<OutboxOp>> _dropRefusedEdits(
    AppDatabase db,
    String localId,
  ) async {
    final refused = [
      for (final op in await db.openOpsOf(localId))
        if (op.state == OpState.rejected && !op.type.creates) op,
    ];
    await db.removeOps(refused.map((o) => o.seq));
    return refused;
  }

  Future<LocalRecitation?> _row(AppDatabase db, String localId) => (db.select(
    db.recitations,
  )..where((r) => r.localId.equals(localId))).getSingleOrNull();

  Future<String?> _circleName(int circleId) async {
    final db = _db;
    if (db == null) return null;
    return (await (db.select(
      db.circles,
    )..where((c) => c.id.equals(circleId))).getSingleOrNull())?.name;
  }
}

/// A recitation and its ops, set aside while its correction is tried.
class _Copy {
  _Copy(this.row, this.ops);

  final LocalRecitation? row;
  final List<OutboxOp> ops;

  static Future<_Copy> take(AppDatabase db, String localId) async {
    final row = db.select(db.recitations)
      ..where((r) => r.localId.equals(localId));
    final copy = _Copy(
      await row.getSingleOrNull(),
      await db.openOpsOf(localId),
    );
    await (db.delete(
      db.recitations,
    )..where((r) => r.localId.equals(localId))).go();
    await db.removeOps(copy.ops.map((o) => o.seq));
    return copy;
  }

  Future<void> putBack(AppDatabase db) async {
    final row = this.row;
    if (row != null) await db.into(db.recitations).insert(row);
    await db.putBack(ops);
  }
}

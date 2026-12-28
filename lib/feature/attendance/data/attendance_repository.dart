import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:uuid/uuid.dart';

/// What happened when the teacher asked for a new session.
sealed class NewSession {
  const NewSession();
}

class SessionStarted extends NewSession {
  const SessionStarted(this.session);
  final AttendanceSessionModel session;
}

/// A circle has one session a day, and this day has one.
class SessionExists extends NewSession {
  const SessionExists(this.session);
  final AttendanceSessionModel session;
}

class SessionNotStarted extends NewSession {
  const SessionNotStarted(this.failure);
  final Failure failure;
}

/// Attendance sessions, from this phone and from the server.
///
/// A new session stays a draft on the phone while the teacher marks it. Saving
/// sends the opening and the marks together, so nobody ever sees the whole
/// circle as absent in between.
class AttendanceRepository {
  AttendanceRepository({
    required this.api,
    required this.engine,
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4;

  static const _freshEnough = Duration(minutes: 1);
  static const _refreshPatience = Duration(seconds: 4);
  static const _noticePatience = Duration(seconds: 2);

  final ApiConsumer api;
  final SyncEngine engine;
  final String Function() _newId;

  AppDatabase? get _db => engine.store.db;

  Stream<void> get changes => engine.changes;

  // ── Reading ─────────────────────────────────────────────────────────────

  Future<Either<Failure, PaginatedResult<AttendanceSessionModel>>> page(
    int circleId, {
    int page = 1,
  }) async {
    try {
      final response =
          await api.get(
                EndPoint.circleSessions(circleId),
                queryParameter: {'page': page, 'per_page': 15},
              )
              as Map<String, dynamic>;
      return Right(
        PaginatedResult(
          items: [
            for (final item in response['data'] as List)
              AttendanceSessionModel.fromJson(item as Map<String, dynamic>),
          ],
          meta: PaginationMeta.of(response),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  /// The last two weeks on this phone, newest first. Null when there is no
  /// copy yet.
  Future<List<AttendanceSessionModel>?> local(int circleId) async {
    final db = _db;
    if (db == null || await db.readMeta(SnapshotMeta.updatedAt) == null) {
      return null;
    }
    return _localSessions(db, circleId);
  }

  /// The attendance of [date] in every circle that has any, by circle.
  Stream<Map<int, DayAttendance>> watchDay(String date) {
    final db = _db;
    if (db == null) return const Stream.empty();
    final total = db.attendanceRecords.studentId.count();
    final attended = db.attendanceRecords.studentId.count(
      filter: db.attendanceRecords.status.isIn(const ['present', 'late']),
    );
    final query =
        db.select(db.sessions).join([
            leftOuterJoin(
              db.attendanceRecords,
              db.attendanceRecords.sessionId.equalsExp(db.sessions.localId),
              useColumns: false,
            ),
          ])
          ..addColumns([total, attended])
          ..where(db.sessions.date.equals(date))
          ..groupBy([db.sessions.localId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.readTable(db.sessions).circleId: DayAttendance(
            localId: row.readTable(db.sessions).localId,
            isDraft: row.readTable(db.sessions).isDraft,
            attended: row.read(attended) ?? 0,
            total: row.read(total) ?? 0,
          ),
      },
    );
  }

  /// [server] with this phone's drafts and unsent sessions.
  Future<List<AttendanceSessionModel>> withUnsent(
    List<AttendanceSessionModel> server,
    int circleId,
  ) async {
    final db = _db;
    if (db == null) return server;
    final mine = {
      for (final s in await _localSessions(db, circleId))
        if (s.isDraft || s.sync != SyncMark.synced) s.date: s,
    };
    final days = {for (final s in server) s.date};
    return [
      for (final s in mine.values)
        if (!days.contains(s.date)) s,
      for (final s in server)
        switch (mine[s.date]) {
          null => s,
          final local => _named(local, s.openedBy),
        },
    ];
  }

  static AttendanceSessionModel _named(
    AttendanceSessionModel session,
    String? openedBy,
  ) => AttendanceSessionModel(
    localId: session.localId,
    serverId: session.serverId,
    circleId: session.circleId,
    date: session.date,
    openedBy: session.openedBy ?? openedBy,
    status: session.status,
    notes: session.notes,
    records: session.records,
    isDraft: session.isDraft,
    sync: session.sync,
  );

  /// One session with its records: the teacher's own version while it is not
  /// sent yet, otherwise the server's, otherwise the copy on this phone.
  Future<Either<Failure, AttendanceSessionModel>> session(
    String localId,
  ) async {
    final local = await _localSession(localId);
    final serverId = local?.serverId ?? _serverIdIn(localId);
    if (local != null &&
        (serverId == null || local.isDraft || local.sync != SyncMark.synced)) {
      return Right(local);
    }
    if (local != null && !engine.status.value.online) return Right(local);
    if (serverId == null) return const Left(NotFoundFailure());

    try {
      final response = await api.get(EndPoint.session(serverId));
      final session = AttendanceSessionModel.fromJson(
        (response as Map)['data'] as Map<String, dynamic>,
      );
      return Right(_onLocalBase(session, local));
    } catch (e, stackTrace) {
      final failure = Failure.from(e, stackTrace);
      final unreachable = failure.isUnreachable;
      return local != null && unreachable ? Right(local) : Left(failure);
    }
  }

  // ── Telling the parents ─────────────────────────────────────────────────

  /// What the parents will hear about a session that was just saved. Null when
  /// it is not known soon: the marks are saved, and that is what counts.
  Future<ParentsNotice?> noticeAfterSave(String localId) async {
    try {
      final result = await session(localId).timeout(_noticePatience);
      return result.fold((_) => null, (session) => session.parentsNotice);
    } on TimeoutException {
      return null;
    }
  }

  /// Not a mark, so not a change to keep for later: without a connection the
  /// server goes on by itself.
  Future<Either<Failure, ParentsNotice>> changeNotice(
    int sessionId,
    ParentsNoticeAction action,
  ) async {
    try {
      final response = await api.put(
        EndPoint.parentsNotice(sessionId),
        data: {'action': action.name},
      );
      return Right(
        ParentsNotice.from((response as Map)['data'], sessionId: sessionId)!,
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  static int? _serverIdIn(String localId) {
    const prefix = 'server-';
    return localId.startsWith(prefix)
        ? int.tryParse(localId.substring(prefix.length))
        : null;
  }

  /// Older servers do not say when a record last changed. The copy does.
  static AttendanceSessionModel _onLocalBase(
    AttendanceSessionModel session,
    AttendanceSessionModel? local,
  ) {
    if (local == null) return session;
    final base = {for (final r in local.records) r.studentId: r.baseUpdatedAt};
    return session.copyWith(
      localId: local.localId,
      records: [
        for (final r in session.records)
          AttendanceRecordModel(
            studentId: r.studentId,
            studentName: r.studentName,
            status: r.status,
            note: r.note,
            baseUpdatedAt: r.baseUpdatedAt ?? base[r.studentId],
          ),
      ],
    );
  }

  Future<AttendanceSessionModel?> _localSession(String localId) async {
    final db = _db;
    if (db == null) return null;
    // The server's list knows a session made here by its number only.
    final serverId = _serverIdIn(localId);
    final row =
        await (db.select(db.sessions)..where(
              (s) => serverId == null
                  ? s.localId.equals(localId)
                  : s.serverId.equals(serverId),
            ))
            .getSingleOrNull();
    return row == null ? null : (await _models(db, [row])).single;
  }

  Future<List<AttendanceSessionModel>> _localSessions(
    AppDatabase db,
    int circleId,
  ) async => _models(
    db,
    await (db.select(db.sessions)
          ..where((s) => s.circleId.equals(circleId))
          ..orderBy([(s) => OrderingTerm.desc(s.date)]))
        .get(),
  );

  Future<List<AttendanceSessionModel>> _models(
    AppDatabase db,
    List<LocalSession> rows,
  ) async {
    final open = await db.openOps();
    final names = {
      for (final s in await db.select(db.students).get()) s.id: s.fullName,
    };
    final records = await (db.select(
      db.attendanceRecords,
    )..where((r) => r.sessionId.isIn(rows.map((s) => s.localId)))).get();
    return [
      for (final row in rows)
        AttendanceSessionModel(
          localId: row.localId,
          serverId: row.serverId,
          circleId: row.circleId,
          date: row.date,
          status: row.status,
          openedBy: row.startedAt == null ? null : UserSession.name,
          notes: row.notes,
          isDraft: row.isDraft,
          sync: SyncMark.of(open[row.localId] ?? const []),
          records: [
            for (final r in records)
              if (r.sessionId == row.localId)
                AttendanceRecordModel(
                  studentId: r.studentId,
                  studentName: names[r.studentId] ?? 'طالب لم يعد في الحلقة',
                  status: r.status,
                  note: r.note,
                  baseUpdatedAt: r.baseUpdatedAt,
                ),
          ],
        ),
    ];
  }

  // ── A new session ───────────────────────────────────────────────────────

  Future<NewSession> start({
    required int circleId,
    required String date,
    String? notes,
  }) async {
    final db = _db;
    if (db == null) return const SessionNotStarted(SessionExpiredFailure());
    if (UserSession.cycleId == null) {
      return const SessionNotStarted(
        ConflictFailure('لا توجد دورة فعّالة حاليًا'),
      );
    }

    // Someone may have joined the circle or opened the day a moment ago.
    final failure = await _freshen();
    final students =
        await (db.select(db.students)..where(
              (s) => s.circleId.equals(circleId) & s.status.equals('active'),
            ))
            .get();
    final existing =
        await (db.select(db.sessions)
              ..where((s) => s.circleId.equals(circleId) & s.date.equals(date)))
            .getSingleOrNull();
    if (existing != null) {
      return SessionExists((await _models(db, [existing])).single);
    }
    if (students.isEmpty) {
      return SessionNotStarted(
        failure ?? const ConflictFailure('لا يوجد طلاب في هذه الحلقة'),
      );
    }

    final localId = _newId();
    await db.transaction(() async {
      await db
          .into(db.sessions)
          .insert(
            SessionsCompanion.insert(
              localId: localId,
              circleId: circleId,
              date: date,
              status: 'draft',
              notes: Value(notes),
              startedAt: Value(engine.now()),
              isDraft: const Value(true),
            ),
          );
      await db.batch(
        (batch) => batch.insertAll(db.attendanceRecords, [
          for (final student in students)
            AttendanceRecordsCompanion.insert(
              sessionId: localId,
              studentId: student.id,
              status: 'absent',
            ),
        ]),
      );
    });
    return SessionStarted((await _localSession(localId))!);
  }

  Future<Failure?> _freshen() async {
    final updated = engine.status.value.updatedAt;
    if (updated != null && engine.now().difference(updated) < _freshEnough) {
      return null;
    }
    return engine.refresh().timeout(
      _refreshPatience,
      onTimeout: () => const TimeoutFailure(),
    );
  }

  /// Remembers one mark of a draft, in case the app is closed before saving.
  /// Keeps the marks of a draft, by student.
  Future<void> keepDraftMarks(String localId, Map<int, String> marks) async {
    await _db?.batch((batch) {
      for (final MapEntry(key: studentId, value: status) in marks.entries) {
        batch.update(
          _db!.attendanceRecords,
          AttendanceRecordsCompanion(status: Value(status)),
          where: (r) =>
              r.sessionId.equals(localId) & r.studentId.equals(studentId),
        );
      }
    });
  }

  Future<void> discardDraft(String localId) async {
    final db = _db;
    if (db == null) return;
    await (db.delete(
      db.sessions,
    )..where((s) => s.localId.equals(localId) & s.isDraft.equals(true))).go();
  }

  // ── Saving ──────────────────────────────────────────────────────────────

  /// Saves [session]. For one that was saved before, only what changed since
  /// [original] is sent, so another teacher's marks are never touched.
  Future<SaveOutcome> save(
    AttendanceSessionModel session,
    AttendanceSessionModel original,
  ) async {
    final records = session.isDraft
        ? session.records
        : session.changedSince(original);
    if (records.isEmpty) return const SaveApplied([]);

    final db = _db;
    final circleName = db == null
        ? null
        : (await (db.select(
                db.circles,
              )..where((c) => c.id.equals(session.circleId))).getSingleOrNull())
              ?.name;
    final studentName = records.length == 1 ? records.single.studentName : null;
    final before = db == null
        ? null
        : await _SessionCopy.take(db, session.localId);

    return engine.save(
      [
        if (session.isDraft)
          NewOp(
            type: OpType.attendanceOpen,
            entityId: session.localId,
            createdAt: before?.row?.startedAt,
            circleName: circleName,
            payload: {
              'client_uuid': session.localId,
              'cycle_id': UserSession.cycleId,
              'circle_id': session.circleId,
              'date': session.date,
              'notes': ?session.notes,
            },
          ),
        NewOp(
          type: OpType.attendanceRecords,
          entityId: session.localId,
          circleName: circleName,
          studentName: studentName,
          payload: {
            if (session.serverId != null)
              'session_id': session.serverId
            else
              'session_client_uuid': session.localId,
            // For the sync centre only: the server ignores it.
            'date': session.date,
            'records': [
              for (final r in records)
                {
                  'student_id': r.studentId,
                  'status': r.status,
                  'note': r.note,
                  'base_updated_at': ?r.baseUpdatedAt,
                },
            ],
          },
        ),
      ],
      write: (db) async {
        // An earlier refusal of this session gets another chance first.
        await db.retryEntity(session.localId);
        await _store(db, session, before?.row);
      },
      undo: (db) async => before?.putBack(db, session.localId),
    );
  }

  static Future<void> _store(
    AppDatabase db,
    AttendanceSessionModel session,
    LocalSession? row,
  ) async {
    await db
        .into(db.sessions)
        .insertOnConflictUpdate(
          SessionsCompanion.insert(
            localId: session.localId,
            serverId: Value(session.serverId),
            circleId: session.circleId,
            date: session.date,
            status: session.isDraft ? 'submitted' : session.status,
            notes: Value(session.notes),
            startedAt: Value(row?.startedAt),
            isDraft: const Value(false),
          ),
        );
    await (db.delete(
      db.attendanceRecords,
    )..where((r) => r.sessionId.equals(session.localId))).go();
    await db.batch(
      (batch) => batch.insertAll(db.attendanceRecords, [
        for (final r in session.records)
          AttendanceRecordsCompanion.insert(
            sessionId: session.localId,
            studentId: r.studentId,
            status: r.status,
            note: Value(r.note),
            baseUpdatedAt: Value(r.baseUpdatedAt),
          ),
      ]),
    );
  }
}

/// A session as it was before a save, to go back to when it is refused.
class _SessionCopy {
  _SessionCopy(this.row, this.records);

  final LocalSession? row;
  final List<LocalRecord> records;

  static Future<_SessionCopy> take(AppDatabase db, String localId) async =>
      _SessionCopy(
        await (db.select(
          db.sessions,
        )..where((s) => s.localId.equals(localId))).getSingleOrNull(),
        await (db.select(
          db.attendanceRecords,
        )..where((r) => r.sessionId.equals(localId))).get(),
      );

  Future<void> putBack(AppDatabase db, String localId) async {
    await (db.delete(
      db.sessions,
    )..where((s) => s.localId.equals(localId))).go();
    final row = this.row;
    if (row == null) return;
    await db.into(db.sessions).insert(row);
    await db.batch((batch) => batch.insertAll(db.attendanceRecords, records));
  }
}

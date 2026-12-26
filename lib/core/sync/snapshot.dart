import 'package:drift/drift.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid_core/format/json_num.dart';

/// The local id of a record that came from the server.
String serverLocalId(int serverId) => 'server-$serverId';

/// Replaces the local copy with the answer of `GET /offline/bootstrap`.
///
/// Records with a save still on its way stay as the teacher left them, and so
/// do those in [changedMeanwhile]: the answer may be older than their save.
Future<void> storeSnapshot(
  AppDatabase db,
  Map<String, dynamic> data, {
  required String? etag,
  required DateTime now,
  Set<String> changedMeanwhile = const {},
}) => db.transaction(() async {
  await _replaceCircles(
    db,
    own: _maps(data['circles']),
    helped: _maps(data['helper_circles']),
  );
  final unsynced = {...await db.unsyncedEntities(), ...changedMeanwhile};
  await _replaceSessions(db, _maps(data['recent_sessions']), unsynced);
  await _replaceRecitations(db, _maps(data['recent_recitations']), unsynced);
  await db.writeMeta(SnapshotMeta.etag, etag ?? '');
  await db.writeMeta(SnapshotMeta.updatedAt, now.toUtc().toIso8601String());
});

/// Asks for the whole copy next time, after a local record was given up and
/// the server's version of it has to come back.
Future<void> forgetSnapshotVersion(AppDatabase db) =>
    db.writeMeta(SnapshotMeta.etag, '');

class SnapshotMeta {
  const SnapshotMeta._();

  static const etag = 'etag';
  static const updatedAt = 'updated_at';
}

List<Map<String, dynamic>> _maps(Object? value) =>
    value is List ? value.cast<Map<String, dynamic>>() : const [];

Future<void> _replaceCircles(
  AppDatabase db, {
  required List<Map<String, dynamic>> own,
  required List<Map<String, dynamic>> helped,
}) async {
  await db.delete(db.circles).go();
  await db.delete(db.students).go();
  await db.batch((batch) {
    for (final (position, circle) in [...own, ...helped].indexed) {
      final circleId = circle['id'] as int;
      batch
        ..insert(
          db.circles,
          CirclesCompanion.insert(
            id: Value(circleId),
            name: circle['name'] as String,
            teacherRole: Value(circle['teacher_role'] as String?),
            isHelper: Value(position >= own.length),
            schedules: _maps(circle['schedules']),
            position: position,
          ),
        )
        ..insertAll(db.students, [
          for (final student in _maps(circle['students']))
            StudentsCompanion.insert(
              circleId: circleId,
              id: student['id'] as int,
              fullName: student['full_name'] as String,
              publicCode: student['public_code'] as String? ?? '',
              status: student['status'] as String? ?? 'active',
              pointsTotal: Value(asIntOrNull(student['points_total'])),
            ),
        ]);
    }
  });
}

Future<void> _replaceSessions(
  AppDatabase db,
  List<Map<String, dynamic>> sessions,
  Set<String> unsynced,
) async {
  await (db.delete(
    db.sessions,
  )..where((s) => s.localId.isNotIn(unsynced) & s.isDraft.equals(false))).go();
  final kept = {
    for (final s in await db.select(db.sessions).get()) (s.circleId, s.date): s,
  };

  for (final session in sessions) {
    final serverId = session['id'] as int;
    final circleId = session['circle_id'] as int;
    final date = session['date'] as String;
    final mine = kept[(circleId, date)];
    if (mine != null && !mine.isDraft) {
      // Still being sent. Only remember which server session it is.
      if (mine.serverId == null) {
        await (db.update(db.sessions)
              ..where((s) => s.localId.equals(mine.localId)))
            .write(SessionsCompanion(serverId: Value(serverId)));
      }
      continue;
    }

    // A draft for a day someone else has opened meanwhile becomes an edit of
    // that session: the marks stay, and nothing has been sent yet.
    if (mine != null) continue;

    final localId =
        session['client_uuid'] as String? ?? serverLocalId(serverId);
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            localId: localId,
            serverId: Value(serverId),
            circleId: circleId,
            date: date,
            status: session['status'] as String,
          ),
        );
    await db.batch(
      (batch) => batch.insertAll(db.attendanceRecords, [
        for (final record in _maps(session['records']))
          AttendanceRecordsCompanion.insert(
            sessionId: localId,
            studentId: record['student_id'] as int,
            status: record['status'] as String,
            note: Value(record['note'] as String?),
            baseUpdatedAt: Value(record['updated_at'] as String?),
          ),
      ]),
    );
  }
}

Future<void> _replaceRecitations(
  AppDatabase db,
  List<Map<String, dynamic>> recitations,
  Set<String> unsynced,
) async {
  await (db.delete(
    db.recitations,
  )..where((r) => r.localId.isNotIn(unsynced))).go();
  final kept = await db.select(db.recitations).get();
  final keptIds = {for (final r in kept) r.localId};
  final keptServerIds = {for (final r in kept) ?r.serverId};

  await db.batch((batch) {
    for (final data in recitations) {
      final serverId = data['id'] as int;
      final localId = data['client_uuid'] as String? ?? serverLocalId(serverId);
      if (keptIds.contains(localId) || keptServerIds.contains(serverId)) {
        continue;
      }
      batch.insert(
        db.recitations,
        RecitationsCompanion.insert(
          localId: localId,
          serverId: Value(serverId),
          circleId: data['circle_id'] as int,
          studentId: data['student_id'] as int,
          recitedAt: data['recited_at'] as String,
          data: data,
        ),
      );
    }
  });
}

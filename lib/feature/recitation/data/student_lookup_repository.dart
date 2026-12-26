import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

/// The student a card belongs to.
class FoundStudent {
  const FoundStudent({
    required this.studentId,
    required this.studentName,
    required this.circleId,
    required this.cycleId,
    required this.canRecite,
    this.circleName,
    this.points,
  });

  final int studentId;
  final String studentName;
  final int circleId;
  final int cycleId;
  final String? circleName;
  final int? points;

  /// Whether this user may record for the student's circle.
  final bool canRecite;
}

/// Finds a student by the code on their card.
class StudentLookupRepository {
  StudentLookupRepository({required this.api, required this.engine});

  final ApiConsumer api;
  final SyncEngine engine;

  Future<Either<Failure, FoundStudent>> byCode(String code) async {
    try {
      final response = await api.get(
        EndPoint.studentLookup,
        queryParameter: {'public_code': code},
      );
      final data = (response as Map)['data'] as Map<String, dynamic>;
      final student = data['student'] as Map<String, dynamic>;
      final circle = data['circle'] as Map<String, dynamic>;
      final circleId = circle['id'] as int;
      return Right(
        FoundStudent(
          studentId: student['id'] as int,
          studentName: student['full_name'] as String,
          circleId: circleId,
          circleName: circle['name'] as String?,
          cycleId: (data['cycle'] as Map)['id'] as int,
          canRecite: await _mayReciteIn(circleId),
          points: asIntOrNull(data['total_points']),
        ),
      );
    } catch (e, stackTrace) {
      final failure = Failure.from(e, stackTrace);
      if (!failure.isUnreachable) {
        return Left(failure);
      }
      final known = await _onThisPhone(code);
      return known == null
          ? const Left(
              NotFoundFailure(
                'لا يوجد اتصال، وهذا الطالب ليس من طلاب حلقاتك المحفوظين '
                'على الجهاز.',
              ),
            )
          : Right(known);
    }
  }

  /// Own circles, circles they help in, and any circle for an examiner.
  Future<bool> _mayReciteIn(int circleId) async {
    if (UserSession.hasFeature('mobile_examiner')) return true;
    final db = engine.store.db;
    // Not known yet: the server decides when the recitation is saved.
    if (db == null || await db.readMeta(SnapshotMeta.updatedAt) == null) {
      return true;
    }
    final circle = db.select(db.circles)..where((c) => c.id.equals(circleId));
    if (await circle.getSingleOrNull() != null) return true;
    // It may have been given to them since the last copy.
    return await engine.refresh() == null &&
        await circle.getSingleOrNull() != null;
  }

  Future<FoundStudent?> _onThisPhone(String code) async {
    final db = engine.store.db;
    final cycleId = UserSession.cycleId;
    if (db == null || cycleId == null) return null;
    final wanted = code.toUpperCase();
    final student =
        await (db.select(db.students)
              ..where((s) => s.publicCode.upper().equals(wanted))
              ..limit(1))
            .getSingleOrNull();
    if (student == null) return null;
    return FoundStudent(
      studentId: student.id,
      studentName: student.fullName,
      circleId: student.circleId,
      cycleId: cycleId,
      canRecite: true,
      points: student.pointsTotal,
    );
  }
}

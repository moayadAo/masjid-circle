import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';

/// Whom to record a recitation for.
class FoundStudent {
  const FoundStudent({
    required this.studentId,
    required this.studentName,
    required this.circleId,
    required this.cycleId,
  });

  final int studentId;
  final String studentName;
  final int circleId;
  final int cycleId;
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
      return Right(
        FoundStudent(
          studentId: student['id'] as int,
          studentName: student['full_name'] as String,
          circleId: (data['circle'] as Map)['id'] as int,
          cycleId: (data['cycle'] as Map)['id'] as int,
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
    );
  }
}

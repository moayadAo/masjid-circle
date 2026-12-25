import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// Exams are read from the server only. A new one can wait on the phone;
/// changing or deleting one needs a connection.
class ExamsRepository {
  const ExamsRepository({required this.api, required this.engine});

  final ApiConsumer api;
  final SyncEngine engine;

  Future<Either<Failure, PaginatedResult<Exam>>> page(
    ExamScope scope,
    ExamFilter filter, {
    required int page,
  }) async {
    final (address, query) = switch (scope) {
      CircleExams(:final circleId) => (
        EndPoint.circleExams,
        {'circle_id': circleId},
      ),
      OwnStudentExams(:final studentId) => (
        EndPoint.circleExams,
        {'student_id': studentId},
      ),
      MosqueExams() => (
        EndPoint.mosqueExams,
        {'cycle_id': ?UserSession.cycleId},
      ),
      MosqueStudentExams(:final studentId) => (
        EndPoint.mosqueExams,
        {'student_id': studentId},
      ),
    };
    try {
      final response =
          await api.get(
                address,
                queryParameter: {
                  ...filter.toQuery(),
                  ...query,
                  'page': page,
                  'per_page': 20,
                },
              )
              as Map<String, dynamic>;
      return Right(
        PaginatedResult(
          items: [
            for (final row in response['data'] as List)
              Exam.fromJson(row as Map<String, dynamic>),
          ],
          meta: PaginationMeta.of(response),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  /// Saves a new exam. Calling again with the same [clientUuid] never adds a
  /// second one. Until it is sent, it is listed in the sync centre only.
  ///
  /// [replaces] is a refused one that was corrected. It is dropped once the new
  /// one is accepted or queued.
  Future<SaveOutcome> create(
    ExamInput input, {
    required String clientUuid,
    String? studentName,
    String? circleName,
    String? replaces,
  }) {
    var refused = const <OutboxOp>[];
    return engine.save(
      [
        NewOp(
          type: OpType.juzExamCreate,
          entityId: clientUuid,
          payload: {...input.toJson(), 'client_uuid': clientUuid},
          studentName: studentName,
          circleName: circleName,
        ),
      ],
      write: (db) async {
        if (replaces == null) return;
        refused = await db.openOpsOf(replaces);
        await db.removeOps(refused.map((op) => op.seq));
      },
      undo: (db) => db.putBack(refused),
    );
  }

  /// Sending the same change twice leaves the same exam, so it needs no id.
  Future<Either<Failure, Unit>> update(int id, ExamInput input) =>
      _change(() => api.put(EndPoint.mosqueExam(id), data: input.toEditJson()));

  Future<Either<Failure, Unit>> delete(int id) =>
      _change(() => api.delete(EndPoint.mosqueExam(id)));

  Future<Either<Failure, Unit>> _change(Future<void> Function() send) async {
    try {
      await send();
      return const Right(unit);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

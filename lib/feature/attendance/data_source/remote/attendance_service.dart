import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/attendance/data_source/model/attendance_models.dart';
import 'package:masjid/shared/models/pagination_model.dart';

abstract class AttendanceService {
  /// GET /circles/{circleId}/attendance-sessions (paginated)
  Future<Either<Failure, PaginatedResult<AttendanceSessionModel>>>
  getCircleSessions({required int circleId, int page = 1, int perPage = 15});

  /// POST /attendance-sessions — create + get pre-filled records
  Future<Either<Failure, AttendanceSessionModel>> openSession({
    required int circleId,
    required String date,
    int? scheduleId,
    String? notes,
    required String clientUuid,
  });

  /// GET /attendance-sessions/{sessionId}
  Future<Either<Failure, AttendanceSessionModel>> getSession({
    required int sessionId,
  });

  /// POST /attendance-sessions/{sessionId}/records — bulk submit
  Future<Either<Failure, AttendanceSessionModel>> submitRecords({
    required int sessionId,
    required List<AttendanceRecordModel> records,
    required String idempotencyKey,
  });

  /// PATCH /attendance-records/{recordId} — update single record
  Future<Either<Failure, AttendanceRecordModel>> updateSingleRecord({
    required int recordId,
    required String status,
    String? note,
  });

  /// PATCH /attendance-sessions/{sessionId} — bulk update + session info
  Future<Either<Failure, AttendanceSessionModel>> updateSession({
    required int sessionId,
    String? date,
    String? notes,
    List<AttendanceRecordModel>? records,
  });
}

class AttendanceServiceImpl implements AttendanceService {
  final ApiConsumer apiConsumer;

  AttendanceServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, PaginatedResult<AttendanceSessionModel>>>
  getCircleSessions({
    required int circleId,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.circleSessions(circleId),
        queryParameter: {'page': page, 'per_page': perPage},
      );
      final items = (response['data'] as List)
          .map(
            (e) => AttendanceSessionModel.fromJson(e as Map<String, dynamic>),
          )
          .toList();
      final meta = PaginationMeta.of(response as Map<String, dynamic>);
      return Right(PaginatedResult(items: items, meta: meta));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, AttendanceSessionModel>> openSession({
    required int circleId,
    required String date,
    int? scheduleId,
    String? notes,
    required String clientUuid,
  }) async {
    try {
      final response = await apiConsumer.post(
        EndPoint.sessions,
        data: {
          'circle_id': circleId,
          'date': date,
          'schedule_id': ?scheduleId,
          'notes': ?notes,
          'client_uuid': clientUuid,
        },
        idempotencyKey: clientUuid,
      );
      return Right(
        AttendanceSessionModel.fromJson(
          response['data'] as Map<String, dynamic>,
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, AttendanceSessionModel>> getSession({
    required int sessionId,
  }) async {
    try {
      final response = await apiConsumer.get(EndPoint.session(sessionId));
      return Right(
        AttendanceSessionModel.fromJson(
          response['data'] as Map<String, dynamic>,
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, AttendanceSessionModel>> submitRecords({
    required int sessionId,
    required List<AttendanceRecordModel> records,
    required String idempotencyKey,
  }) async {
    try {
      final response = await apiConsumer.post(
        EndPoint.sessionRecords(sessionId),
        data: {'records': records.map((r) => r.toRequestJson()).toList()},
        idempotencyKey: idempotencyKey,
      );
      return Right(
        AttendanceSessionModel.fromJson(
          response['data'] as Map<String, dynamic>,
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, AttendanceRecordModel>> updateSingleRecord({
    required int recordId,
    required String status,
    String? note,
  }) async {
    try {
      final response = await apiConsumer.patch(
        EndPoint.attendanceRecord(recordId),
        data: {'status': status, 'note': ?note},
      );
      return Right(
        AttendanceRecordModel.fromJson(
          response['data'] as Map<String, dynamic>,
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, AttendanceSessionModel>> updateSession({
    required int sessionId,
    String? date,
    String? notes,
    List<AttendanceRecordModel>? records,
  }) async {
    try {
      final body = <String, dynamic>{
        'date': ?date,
        'notes': ?notes,
        if (records != null)
          'records': records.map((r) => r.toRequestJson()).toList(),
      };
      final response = await apiConsumer.patch(
        EndPoint.session(sessionId),
        data: body,
      );
      return Right(
        AttendanceSessionModel.fromJson(
          response['data'] as Map<String, dynamic>,
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

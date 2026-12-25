import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/shared/models/pagination_model.dart';

import '../../data/models/examiner_student_model.dart';
import '../../data/models/juz_exam_input.dart';
import '../../data/models/juz_exam_model.dart';

abstract class ExaminerService {
  /// GET /teacher/students
  Future<Either<Failure, PaginatedResult<ExaminerStudentModel>>> getStudents({
    String? search,
    String? status,
    String? schoolGrade,
    int? circleId,
    bool? studentWithoutCircle,
    int page = 1,
    int perPage = 10,
    String? orderBy,
    String? orderDirection,
    bool unlimited = false,
  });

  /// GET /teacher/students/by-barcode
  Future<Either<Failure, ExaminerStudentModel>> getStudentByBarcode({
    required String publicCode,
  });

  /// GET /teacher/students/{student}/juz-exams
  Future<Either<Failure, PaginatedResult<JuzExamModel>>> getStudentJuzExams({
    required int studentId,
    int? juzNumber,
    String? rating,
    String? date,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String? orderBy,
    String? orderDirection,
  });

  /// GET /teacher/juz-exams (mosque-wide)
  Future<Either<Failure, PaginatedResult<JuzExamModel>>> getAllJuzExams({
    int? studentId,
    int? circleId,
    int? teacherId,
    int? juzNumber,
    String? rating,
    String? date,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String? orderBy,
    String? orderDirection,
  });

  /// POST /teacher/juz-exams. Calling again with the same [clientUuid]
  /// returns the saved exam instead of adding a second.
  Future<Either<Failure, JuzExamModel>> createJuzExam(
    JuzExamInput input, {
    required String clientUuid,
  });

  /// GET /teacher/juz-exams/{id}
  Future<Either<Failure, JuzExamModel>> getJuzExam({required int examId});

  /// PATCH /teacher/juz-exams/{id}
  Future<Either<Failure, JuzExamModel>> updateJuzExam({
    required int examId,
    int? juzNumber,
    String? rating,
    String? passedAt,
    String? notes,
  });

  /// DELETE /teacher/juz-exams/{id}
  Future<Either<Failure, bool>> deleteJuzExam({required int examId});
}

class ExaminerServiceImpl implements ExaminerService {
  final ApiConsumer apiConsumer;

  ExaminerServiceImpl({required this.apiConsumer});

  static const String _base = 'api/mobile/v1/teacher';
  static const String _students = '$_base/students';
  static const String _studentByBarcode = '$_base/students/by-barcode';
  static String _studentJuzExams(int studentId) =>
      '$_base/students/$studentId/juz-exams';
  static const String _juzExams = '$_base/juz-exams';
  static String _juzExam(int id) => '$_base/juz-exams/$id';

  @override
  Future<Either<Failure, PaginatedResult<ExaminerStudentModel>>> getStudents({
    String? search,
    String? status,
    String? schoolGrade,
    int? circleId,
    bool? studentWithoutCircle,
    int page = 1,
    int perPage = 10,
    String? orderBy,
    String? orderDirection,
    bool unlimited = false,
  }) async {
    try {
      final cycleId = UserSession.cycleId;
      final response = await apiConsumer.get(
        _students,
        queryParameter: {
          if (search != null && search.isNotEmpty) 'search': search,
          // if (status != null) 'status': status,
          // if (schoolGrade != null) 'school_grade': schoolGrade,
          // if (circleId != null) 'circle_id': circleId,
          'cycle_id': ?cycleId,

          // if (studentWithoutCircle != null)
          //   'student_without_circle': studentWithoutCircle,
          'page': page,
          'per_page': perPage,
          // if (orderBy != null) 'order_by': orderBy,
          // if (orderDirection != null) 'order_direction': orderDirection,
          // if (unlimited) 'unlimited': true,
        },
      );
      final items = (response['data'] as List)
          .map((e) => ExaminerStudentModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.fromJson(
        response['meta']['pagination'] as Map<String, dynamic>,
      );
      return Right(PaginatedResult(items: items, meta: meta));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, ExaminerStudentModel>> getStudentByBarcode({
    required String publicCode,
  }) async {
    try {
      final response = await apiConsumer.get(
        _studentByBarcode,
        queryParameter: {'public_code': publicCode},
      );
      return Right(
        ExaminerStudentModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<JuzExamModel>>> getStudentJuzExams({
    required int studentId,
    int? juzNumber,
    String? rating,
    String? date,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String? orderBy,
    String? orderDirection,
  }) async {
    try {
      final response = await apiConsumer.get(
        _studentJuzExams(studentId),
        queryParameter: {
          if (juzNumber != null) 'juz_number': juzNumber,
          if (rating != null) 'rating': rating,
          if (date != null) 'date': date,
          if (dateFrom != null) 'date_from': dateFrom,
          if (dateTo != null) 'date_to': dateTo,
          'page': page,
          'per_page': perPage,
          if (orderBy != null) 'order_by': orderBy,
          if (orderDirection != null) 'order_direction': orderDirection,
        },
      );
      final items = (response['data'] as List)
          .map((e) => JuzExamModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.fromJson(
        response['meta'] as Map<String, dynamic>,
      );
      return Right(PaginatedResult(items: items, meta: meta));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<JuzExamModel>>> getAllJuzExams({
    int? studentId,
    int? circleId,
    int? teacherId,
    int? juzNumber,
    String? rating,
    String? date,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String? orderBy,
    String? orderDirection,
  }) async {
    try {
      final cycleId = UserSession.cycleId;
      final response = await apiConsumer.get(
        _juzExams,
        queryParameter: {
          // if (studentId != null) 'student_id': studentId,
          // if (circleId != null) 'circle_id': circleId,
          'cycle_id': ?cycleId,
          // if (teacherId != null) 'teacher_id': teacherId,
          if (juzNumber != null) 'juz_number': juzNumber,
          if (rating != null) 'rating': rating,
          if (date != null) 'date': date,
          if (dateFrom != null) 'date_from': dateFrom,
          if (dateTo != null) 'date_to': dateTo,
          'page': page,
          'per_page': perPage,
          if (orderBy != null) 'order_by': orderBy,
          if (orderDirection != null) 'order_direction': orderDirection,
        },
      );
      final items = (response['data'] as List)
          .map((e) => JuzExamModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.fromJson(
        response['meta']['pagination'] as Map<String, dynamic>,
      );
      return Right(PaginatedResult(items: items, meta: meta));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, JuzExamModel>> createJuzExam(
    JuzExamInput input, {
    required String clientUuid,
  }) async {
    try {
      final response = await apiConsumer.post(
        _juzExams,
        data: {...input.toJson(), 'client_uuid': clientUuid},
        idempotencyKey: clientUuid,
      );
      return Right(
        JuzExamModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, JuzExamModel>> getJuzExam({
    required int examId,
  }) async {
    try {
      final response = await apiConsumer.get(_juzExam(examId));
      return Right(
        JuzExamModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, JuzExamModel>> updateJuzExam({
    required int examId,
    int? juzNumber,
    String? rating,
    String? passedAt,
    String? notes,
  }) async {
    try {
      final response = await apiConsumer.patch(
        _juzExam(examId),
        data: {
          if (juzNumber != null) 'juz_number': juzNumber,
          if (rating != null) 'rating': rating,
          if (passedAt != null) 'passed_at': passedAt,
          if (notes != null) 'notes': notes,
        },
      );
      return Right(
        JuzExamModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, bool>> deleteJuzExam({required int examId}) async {
    try {
      await apiConsumer.delete(_juzExam(examId));
      return const Right(true);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

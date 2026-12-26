import 'package:dartz/dartz.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

abstract class ExaminerService {
  /// GET /teacher/students
  Future<Either<Failure, PaginatedResult<ExaminerStudentModel>>> getStudents({
    String search = '',
    bool includeInactive = false,
    int page = 1,
  });

  /// GET /teacher/students/by-barcode
  Future<Either<Failure, ExaminerStudentModel>> getStudentByBarcode({
    required String publicCode,
    bool includeInactive = false,
  });
}

class ExaminerServiceImpl implements ExaminerService {
  final ApiConsumer apiConsumer;

  ExaminerServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, PaginatedResult<ExaminerStudentModel>>> getStudents({
    String search = '',
    bool includeInactive = false,
    int page = 1,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.examinerStudents,
        queryParameter: {
          if (search.isNotEmpty) 'search': search,
          // An archived student is in no circle of this cycle.
          if (includeInactive)
            'include_inactive': 1
          else
            'cycle_id': ?UserSession.cycleId,
          'page': page,
          'per_page': 15,
          'order_by': 'full_name',
        },
      );
      final items = (response['data'] as List)
          .map((e) => ExaminerStudentModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = PaginationMeta.of(response as Map<String, dynamic>);
      return Right(PaginatedResult(items: items, meta: meta));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, ExaminerStudentModel>> getStudentByBarcode({
    required String publicCode,
    bool includeInactive = false,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.studentByBarcode,
        queryParameter: {
          'public_code': publicCode,
          if (includeInactive) 'include_inactive': 1,
        },
      );
      return Right(
        ExaminerStudentModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

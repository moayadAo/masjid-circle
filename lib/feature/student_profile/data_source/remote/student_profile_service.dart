// student_profile_service.dart

import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_recitation_detail_model.dart';

abstract class StudentProfileService {
  Future<Either<Failure, StudentDetailModel>> getStudentDetail({
    required int studentId,
  });

  Future<Either<Failure, StudentRecitationsPageModel>> getStudentRecitations({
    required int studentId,
    int page = 1,
    int perPage = 15,
    String? fromDate,
    String? toDate,
  });
}

class StudentProfileServiceImpl implements StudentProfileService {
  final ApiConsumer apiConsumer;

  StudentProfileServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, StudentDetailModel>> getStudentDetail({
    required int studentId,
  }) async {
    try {
      final response = await apiConsumer.get(EndPoint.student(studentId));
      return Right(
        StudentDetailModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, StudentRecitationsPageModel>> getStudentRecitations({
    required int studentId,
    int page = 1,
    int perPage = 15,
    String? fromDate,
    String? toDate,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.studentRecitations(studentId),
        queryParameter: {
          'page': page,
          'per_page': perPage,
          if (fromDate != null && fromDate.isNotEmpty) 'from_date': fromDate,
          if (toDate != null && toDate.isNotEmpty) 'to_date': toDate,
        },
      );
      return Right(
        StudentRecitationsPageModel.fromJson(response as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

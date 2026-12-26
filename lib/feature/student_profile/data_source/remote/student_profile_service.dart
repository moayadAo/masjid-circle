import 'package:dartz/dartz.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

abstract class StudentProfileService {
  Future<Either<Failure, StudentDetailModel>> getStudentDetail({
    required int studentId,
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
}

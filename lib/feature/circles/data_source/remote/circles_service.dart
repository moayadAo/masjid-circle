import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/circles/data_source/model/circle_model.dart';
import 'package:masjid/feature/circles/data_source/model/circle_student_model.dart';

abstract class CirclesService {
  Future<Either<Failure, List<CircleModel>>> getMyCircles();
  Future<Either<Failure, List<CircleStudentModel>>> getCircleStudents({
    required int circleId,
  });
}

class CirclesServiceImpl implements CirclesService {
  final ApiConsumer apiConsumer;

  CirclesServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, List<CircleModel>>> getMyCircles() async {
    try {
      final response = await apiConsumer.get(EndPoint.myCircles);
      final list = (response['data'] as List)
          .map((e) => CircleModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return Right(list);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, List<CircleStudentModel>>> getCircleStudents({
    required int circleId,
  }) async {
    try {
      final response = await apiConsumer.get(EndPoint.circleStudents(circleId));
      final list = (response['data'] as List)
          .map((e) => CircleStudentModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return Right(list);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

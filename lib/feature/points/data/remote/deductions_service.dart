import 'package:dartz/dartz.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/points/data/model/deductions.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

/// Deductions by the teacher. Only with a connection: the balance has to be
/// confirmed by the server.
class DeductionsService {
  const DeductionsService({required this.api});

  final ApiConsumer api;

  Future<Either<Failure, DeductionPreview>> preview({
    required int studentId,
    required int circleId,
  }) async {
    try {
      final response =
          await api.get(
                EndPoint.deductionPreview(studentId),
                queryParameter: {'circle_id': circleId},
              )
              as Map;
      return Right(
        DeductionPreview.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  Future<Either<Failure, Deduction>> deduct({
    required int studentId,
    required int circleId,
    required PointsInput input,
    required String clientUuid,
  }) async {
    try {
      final response =
          await api.post(
                EndPoint.studentDeductions(studentId),
                data: {
                  'client_uuid': clientUuid,
                  'circle_id': circleId,
                  ...input.toJson(),
                },
              )
              as Map;
      return Right(
        Deduction.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  /// Returns the student's balance afterwards.
  Future<Either<Failure, int>> undo(int deductionId) async {
    try {
      final response = await api.delete(EndPoint.deduction(deductionId)) as Map;
      final balance = (response['data'] as Map)['balance'] as Map;
      return Right((balance['total'] as num).toInt());
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

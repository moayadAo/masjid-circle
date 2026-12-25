import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// Rewards from the teacher's budget. Only with a connection: the server alone
/// knows what is left.
class RewardsService {
  const RewardsService({required this.api});

  final ApiConsumer api;

  Future<Either<Failure, RewardBudget>> budget(int circleId) async {
    try {
      final response = await api.get(EndPoint.rewardBudget(circleId)) as Map;
      return Right(
        RewardBudget.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  /// Gives every student the same, or nobody anything. Returns what is left.
  Future<Either<Failure, RewardBudget>> grant(
    int circleId, {
    required List<int> studentIds,
    required PointsInput input,
    required String clientUuid,
  }) async {
    try {
      final response =
          await api.post(
                EndPoint.rewards(circleId),
                data: {
                  'client_uuid': clientUuid,
                  'items': [
                    for (final id in studentIds)
                      {'student_id': id, ...input.toJson()},
                  ],
                },
              )
              as Map;
      final data = response['data'] as Map;
      return Right(
        RewardBudget.fromJson(data['budget'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  Future<Either<Failure, PaginatedResult<RewardGrant>>> grants(
    int circleId, {
    required int page,
  }) async {
    try {
      final response =
          await api.get(
                EndPoint.rewards(circleId),
                queryParameter: {'page': page, 'per_page': 20},
              )
              as Map<String, dynamic>;
      return Right(
        PaginatedResult(
          items: [
            for (final row in response['data'] as List)
              RewardGrant.fromJson(row as Map<String, dynamic>),
          ],
          meta: PaginationMeta.of(response),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

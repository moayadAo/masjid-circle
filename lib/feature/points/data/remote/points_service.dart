import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// A student's points, movement by movement.
class PointsService {
  const PointsService({required this.api});

  final ApiConsumer api;

  Future<Either<Failure, LedgerPage>> ledger(
    int studentId,
    LedgerFilter filter, {
    required int page,
  }) async {
    try {
      final response =
          await api.get(
                EndPoint.studentPoints(studentId),
                queryParameter: {
                  ...filter.toQuery(cycleId: UserSession.cycleId),
                  'page': page,
                  'per_page': 20,
                },
              )
              as Map<String, dynamic>;
      return Right(
        LedgerPage(
          entries: PaginatedResult(
            items: [
              for (final row in response['data'] as List)
                PointEntry.fromJson(row as Map<String, dynamic>),
            ],
            meta: PaginationMeta.of(response),
          ),
          summary: LedgerSummary.fromJson(
            (response['meta'] as Map)['summary'] as Map<String, dynamic>,
          ),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

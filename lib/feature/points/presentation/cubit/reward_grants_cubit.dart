import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/data/remote/rewards_service.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// The rewards this teacher gave in one circle this period.
class RewardGrantsCubit extends PagedListCubit<RewardGrant> {
  RewardGrantsCubit({required this.service, required this.circleId});

  final RewardsService service;
  final int circleId;

  @override
  Future<List<RewardGrant>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<RewardGrant>>> fetchPage(int page) =>
      service.grants(circleId, page: page);

  @override
  Future<List<RewardGrant>> withLocalChanges(List<RewardGrant> server) async =>
      server;
}

import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/data/remote/rewards_service.dart';
import 'package:masjid/feature/points/presentation/cubit/points_form_cubit.dart';

/// The budget of one circle.
class RewardBudgetCubit extends RemoteCubit<RewardBudget> {
  RewardBudgetCubit({required this.service, required this.circleId})
    : super(() => service.budget(circleId));

  final RewardsService service;
  final int circleId;
}

/// Rewards one student or several with the same amount.
class GrantRewardCubit extends PointsFormCubit<RewardBudget> {
  GrantRewardCubit({required this.budget, required this.studentIds, super.key});

  final RewardBudgetCubit budget;
  final List<int> studentIds;

  @override
  int get max => budget.state.data?.maxFor(studentIds) ?? 0;

  @override
  Future<Either<Failure, RewardBudget>> send(
    PointsInput input,
    String clientUuid,
  ) => budget.service.grant(
    budget.circleId,
    studentIds: studentIds,
    input: input,
    clientUuid: clientUuid,
  );

  @override
  void onSaved(RewardBudget result) => budget.replace(result);

  @override
  void onRefused() => budget.load();
}

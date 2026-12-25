import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/points/data/model/points_scope.dart';
import 'package:masjid/feature/points/presentation/cubit/grant_reward_cubit.dart';
import 'package:masjid/feature/points/widgets/deduction_sheet.dart';
import 'package:masjid/feature/points/widgets/grant_reward_sheet.dart';
import 'package:masjid/feature/points/widgets/student_points_card.dart';
import 'package:masjid/routing/app_router.dart';

/// The balance on the profile, with a reward or a deduction for teachers of
/// the student's circle.
class StudentPointsSection extends StatefulWidget {
  const StudentPointsSection({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.points,
    required this.onChanged,
  });

  final int studentId;
  final String studentName;
  final StudentPoints points;

  /// The balance on screen is out of date.
  final VoidCallback onChanged;

  @override
  State<StudentPointsSection> createState() => _StudentPointsSectionState();
}

class _StudentPointsSectionState extends State<StudentPointsSection> {
  int? _circleId;
  RewardBudgetCubit? _budget;

  @override
  void initState() {
    super.initState();
    _findCircle();
  }

  @override
  void dispose() {
    _budget?.close();
    super.dispose();
  }

  Future<void> _findCircle() async {
    final circleId = await getIt<CirclesRepository>().circleOf(
      widget.studentId,
    );
    if (!mounted || circleId == null) return;
    setState(() {
      _circleId = circleId;
      if (UserSession.can('can_grant_rewards')) {
        _budget = RewardBudgetCubit(service: getIt(), circleId: circleId)
          ..load();
      }
    });
  }

  void _changed() {
    widget.onChanged();
    // The circle's list shows the same balance.
    getIt<CirclesRepository>().refresh();
  }

  Future<void> _reward() async {
    final changed = await showGrantReward(
      context,
      budget: _budget!,
      students: {widget.studentId: widget.studentName},
    );
    if (changed && mounted) _changed();
  }

  Future<void> _deduct(int circleId) async {
    final changed = await showDeduction(
      context,
      studentId: widget.studentId,
      studentName: widget.studentName,
      circleId: circleId,
    );
    if (changed && mounted) _changed();
  }

  Future<void> _openLedger() async {
    await context.push(
      Routes.pointsLedgerPath(widget.studentId),
      extra: widget.studentName,
    );
    // A deduction may have been taken back there.
    if (mounted) _changed();
  }

  @override
  Widget build(BuildContext context) {
    final circleId = _circleId;
    final budget = _budget;
    Widget card({required bool canReward}) => AccessBuilder(
      builder: (_, access) => StudentPointsCard(
        points: widget.points,
        onOpenLedger: _openLedger,
        onReward: canReward && access.can('can_grant_rewards') ? _reward : null,
        onDeduct: circleId != null && access.can('can_deduct_points')
            ? () => _deduct(circleId)
            : null,
      ),
    );
    if (budget == null) return card(canReward: false);
    return BlocBuilder(
      bloc: budget,
      builder: (_, _) => card(canReward: budget.state.data?.canGrant ?? false),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/student_list_item_widget.dart';
import 'package:masjid/feature/circles/widgets/student_list_item_shimmer.dart';
import 'package:masjid/feature/circles/widgets/students_toolbar.dart';
import 'package:masjid/feature/points/data/model/points_scope.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/presentation/cubit/grant_reward_cubit.dart';
import 'package:masjid/feature/points/widgets/deduction_sheet.dart';
import 'package:masjid/feature/points/widgets/grant_reward_sheet.dart';
import 'package:masjid/feature/points/widgets/reward_budget_card.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/list_state_view.dart';

/// The students of one circle: their points, and what the teacher may do.
class StudentsTab extends StatefulWidget {
  const StudentsTab({
    super.key,
    required this.circleId,
    this.recitationsOnly = false,
  });

  final int circleId;

  /// In a circle the teacher only helps in: no profiles and no points.
  final bool recitationsOnly;

  @override
  State<StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<StudentsTab> {
  late final _budget = RewardBudgetCubit(
    service: getIt(),
    circleId: widget.circleId,
  );
  StudentOrder _order = StudentOrder.name;

  /// Those to reward together. Null while not choosing.
  Set<int>? _chosen;

  CircleStudentsCubit get _students => context.read();

  @override
  void initState() {
    super.initState();
    _loadBudget();
  }

  @override
  void dispose() {
    _budget.close();
    super.dispose();
  }

  Future<void> _loadBudget() async {
    if (widget.recitationsOnly || !UserSession.can('can_grant_rewards')) return;
    await _budget.load();
  }

  Future<void> _refresh() => Future.wait([_students.refresh(), _loadBudget()]);

  void _recite(LocalStudent student, int? cycleId) {
    if (cycleId == null) {
      AppToast.warning(context, 'لا توجد دورة فعّالة حاليًا');
      return;
    }
    context.push(
      Routes.recitationForm,
      extra: RecitationFormArgs(
        studentId: student.id,
        studentName: student.fullName,
        circleId: student.circleId,
        cycleId: cycleId,
        points: student.pointsTotal,
      ),
    );
  }

  Future<void> _reward(Iterable<LocalStudent> students) async {
    final changed = await showGrantReward(
      context,
      budget: _budget,
      students: {for (final s in students) s.id: s.fullName},
    );
    if (!changed || !mounted) return;
    setState(() => _chosen = null);
    await _students.refresh();
  }

  Future<void> _deduct(LocalStudent student) async {
    final changed = await showDeduction(
      context,
      studentId: student.id,
      studentName: student.fullName,
      circleId: widget.circleId,
    );
    if (changed && mounted) await _students.refresh();
  }

  void _toggle(LocalStudent student) {
    final chosen = _chosen!;
    if (chosen.contains(student.id)) {
      setState(() => _chosen = chosen.difference({student.id}));
    } else if (chosen.length >= RewardBudget.maxStudents) {
      AppToast.warning(context, 'يمكن اختيار 50 طالبًا في المرة الواحدة.');
    } else {
      setState(() => _chosen = chosen.union({student.id}));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccessBuilder(
      builder: (context, access) => BlocBuilder(
        bloc: _budget,
        builder: (context, _) =>
            BlocBuilder<CircleStudentsCubit, ListState<LocalStudent>>(
              builder: (context, state) => _content(access, state),
            ),
      ),
    );
  }

  Widget _content(AccessContext access, ListState<LocalStudent> state) {
    final budget = _budget.state.data;
    final canReward =
        access.can('can_grant_rewards') && (budget?.canGrant ?? false);
    final chosen = canReward ? _chosen : null;
    return Column(
      children: [
        Expanded(
          child: ListStateView(
            state: ListState(
              items: _order.sort(state.items),
              loading: state.loading,
              failure: state.failure,
            ),
            onRefresh: _refresh,
            loading: const StudentListShimmer(),
            emptyIcon: Icons.groups_outlined,
            emptyText: 'لا يوجد طلاب في هذه الحلقة',
            spacing: AppSpacing.sm,
            grouped: true,
            header: widget.recitationsOnly
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (canReward) ...[
                        RewardBudgetCard(
                          budget: budget!,
                          onOpenGrants: () => context.push(
                            Routes.rewardGrantsPath(widget.circleId),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      StudentsToolbar(
                        balanceLabel: PointsScope.current(access).label,
                        order: _order,
                        onOrder: (order) => setState(() => _order = order),
                        choosing: chosen != null,
                        onChoose: canReward
                            ? () => setState(
                                () => _chosen = chosen == null ? {} : null,
                              )
                            : null,
                      ),
                    ],
                  ),
            itemBuilder: (_, student) => _item(
              student,
              access: access,
              canReward: canReward,
              chosen: chosen,
            ),
          ),
        ),
        if (chosen != null)
          RewardChosenBar(
            count: chosen.length,
            onReward: () => _reward([
              for (final s in state.items ?? const <LocalStudent>[])
                if (chosen.contains(s.id)) s,
            ]),
          ),
      ],
    );
  }

  Widget _item(
    LocalStudent student, {
    required AccessContext access,
    required bool canReward,
    required Set<int>? chosen,
  }) {
    if (chosen != null) {
      final left = _budget.state.data?.leftByStudent[student.id] ?? 0;
      return StudentListItemWidget(
        student: student,
        selected: chosen.contains(student.id),
        onTap: left > 0 ? () => _toggle(student) : null,
      );
    }
    final full = !widget.recitationsOnly;
    final openProfile = full && access.hasFeature('mobile_student_profile')
        ? () => context.push(Routes.studentProfilePath(student.id))
        : null;
    final recite = access.can('can_create_recitation')
        ? () => _recite(student, access.cycleId)
        : null;
    return StudentListItemWidget(
      student: student,
      onTap: recite ?? openProfile,
      onProfile: recite == null ? null : openProfile,
      onReward: full && canReward ? () => _reward([student]) : null,
      onDeduct: full && access.can('can_deduct_points')
          ? () => _deduct(student)
          : null,
    );
  }
}

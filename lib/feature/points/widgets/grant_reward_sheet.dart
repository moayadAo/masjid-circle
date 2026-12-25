import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/core/widgets/bottom_sheet_frame.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/presentation/cubit/grant_reward_cubit.dart';
import 'package:masjid/feature/points/presentation/cubit/points_form_cubit.dart';
import 'package:masjid/feature/points/widgets/points_form_fields.dart';

/// Rewards [students], by id and name. True when points may have changed.
Future<bool> showGrantReward(
  BuildContext context, {
  required RewardBudgetCubit budget,
  required Map<int, String> students,
}) async =>
    await showFormSheet<bool>(
      context,
      (_) => BlocProvider(
        create: (_) =>
            GrantRewardCubit(budget: budget, studentIds: [...students.keys]),
        child: GrantRewardSheet(names: [...students.values]),
      ),
    ) ??
    false;

class GrantRewardSheet extends StatelessWidget {
  const GrantRewardSheet({super.key, required this.names});

  static const _quickAmounts = [2, 5, 10];

  final List<String> names;

  String get _who => names.length == 1 ? names.single : _count(names.length);

  static String _count(int students) => arabicCount(
    students,
    one: 'طالب واحد',
    two: 'طالبين',
    few: 'طلاب',
    many: 'طالبًا',
  );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GrantRewardCubit>();
    return BlocListener<GrantRewardCubit, PointsFormState<RewardBudget>>(
      listenWhen: (_, now) => now.result != null,
      listener: (context, state) {
        AppToast.success(
          context,
          'تم منح ${pointsCount(state.points)} لـ $_who',
        );
        Navigator.pop(context, true);
      },
      child: PopScope<bool>(
        canPop: false,
        // After a lost answer the points may have been given.
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.pop(context, cubit.state.unconfirmed);
        },
        child: BottomSheetFrame(
          title: 'منح مكافأة',
          subtitle: _who,
          child: BlocBuilder<RewardBudgetCubit, RemoteState<RewardBudget>>(
            bloc: cubit.budget,
            builder: (context, state) {
              final budget = state.data;
              if (budget == null) {
                return PointsSheetWaiting(
                  message: state.failure?.message,
                  onRetry: cubit.budget.load,
                );
              }
              final max = budget.maxFor(cubit.studentIds);
              // Keeps the form after a refusal, so its reason stays readable.
              if (max == 0 && !cubit.state.unconfirmed) {
                return Text(
                  budget.remaining == 0
                      ? 'انتهى رصيد المكافآت لهذه الفترة.'
                      : names.length == 1
                      ? 'أخذ هذا الطالب كل ما يمكن منحه في هذه الفترة.'
                      : 'لا يكفي الرصيد أو حدّ أحد الطلاب لمنح الجميع. '
                            'اختر عددًا أقل.',
                  style: AppTextStyle.bodyLg(context),
                );
              }
              return PointsFormFields(
                cubit: cubit,
                max: max,
                reasons: budget.reasons,
                color: AppColor.primaryContainer,
                quickAmounts: _quickAmounts,
                saveLabel: (points) => names.length == 1
                    ? 'منح ${pointsCount(points)}'
                    : 'منح ${pointsCount(points)} لكل طالب',
                info: (points) => Text(
                  names.length == 1
                      ? 'يمكن منحه حتى ${pointsCount(max)}'
                      : 'المجموع ${pointsCount(points * names.length)} من '
                            '${budget.remaining} متبقية',
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: AppColor.onSurfaceVariant),
                ),
                onSave: cubit.save,
              );
            },
          ),
        ),
      ),
    );
  }
}

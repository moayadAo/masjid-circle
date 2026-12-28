import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/presentation/cubit/reward_grants_cubit.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/ui/points_row.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// The rewards this teacher gave in one circle this period.
class RewardGrantsPage extends StatelessWidget {
  const RewardGrantsPage({super.key, required this.circleId});

  final int circleId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          RewardGrantsCubit(service: getIt(), circleId: circleId)..load(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: const PageAppBar(title: 'مكافآتي هذه الفترة'),
          body: BlocBuilder<RewardGrantsCubit, ListState<RewardGrant>>(
            builder: (context, state) {
              final cubit = context.read<RewardGrantsCubit>();
              return ListStateView(
                state: state,
                onRefresh: cubit.refresh,
                onLoadMore: cubit.loadMore,
                loading: const Center(child: LoadingIndicator()),
                emptyText: 'لم تمنح أي مكافأة في هذه الفترة',
                spacing: AppSpacing.sm,
                grouped: true,
                itemBuilder: (_, grant) => _GrantTile(grant: grant),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GrantTile extends StatelessWidget {
  const _GrantTile({required this.grant});

  final RewardGrant grant;

  @override
  Widget build(BuildContext context) {
    final small = AppTextStyle.caption(context);
    return PointsRowCard(
      trailing: SignedPoints(points: grant.points, cancelled: grant.reversed),
      children: [
        Text(grant.studentName, style: AppTextStyle.labelLg(context, null, 15)),
        Text(
          [grant.reason, ?grant.note, shownDay(grant.day)].join('، '),
          style: small,
        ),
        if (grant.reversed)
          Text(
            grant.reversalReason == null
                ? 'ألغتها الإدارة'
                : 'ألغتها الإدارة: ${grant.reversalReason}',
            style: small.copyWith(color: context.colors.danger),
          ),
      ],
    );
  }
}

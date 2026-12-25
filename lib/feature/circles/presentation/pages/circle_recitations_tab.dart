import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/widgets/list_state_view.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/feature/circles/widgets/circle_recitation/recitation_card.dart';
import 'package:masjid/feature/circles/widgets/circle_recitation/recitations_filter_button.dart';
import 'package:masjid/feature/circles/widgets/circle_recitation/recitations_filter_sheet.dart';
import 'package:masjid/feature/daily_report/widgets/export_report_button.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/recitation/widgets/recitation_actions.dart';

class CircleRecitationsTab extends StatelessWidget {
  final int circleId;
  final String circleName;

  const CircleRecitationsTab({
    super.key,
    required this.circleId,
    required this.circleName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          RecitationsCubit.circle(repository: getIt(), circleId: circleId)
            ..load(),
      child: Builder(
        builder: (context) {
          final cubit = context.watch<RecitationsCubit>();
          return ListStateView(
            state: cubit.state,
            onRefresh: cubit.refresh,
            onLoadMore: cubit.loadMore,
            loading: const LoadingIndicator(),
            emptyText: recitationsEmptyText(filtered: cubit.isFiltered),
            header: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RecitationsFilterButton(
                  isActive: cubit.isFiltered,
                  onTap: () => showRecitationsFilter(context, cubit),
                ),
                ExportReportButton(circleId: circleId, circleName: circleName),
              ],
            ),
            itemBuilder: (_, recitation) => RecitationCard(
              recitation: recitation,
              actions: RecitationActions(recitation: recitation, cubit: cubit),
            ),
          );
        },
      ),
    );
  }
}

String recitationsEmptyText({required bool filtered}) =>
    filtered ? 'لا توجد تسميعات ضمن هذه الفترة' : 'لا توجد تسميعات بعد';

Future<void> showRecitationsFilter(
  BuildContext context,
  RecitationsCubit cubit,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => RecitationsFilterSheet(
    initialFromDate: cubit.fromDate,
    initialToDate: cubit.toDate,
    onApply: (from, to) => cubit.filter(from: from, to: to),
    onClear: cubit.filter,
  ),
);

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid/feature/points/data/remote/deductions_service.dart';
import 'package:masjid/feature/points/presentation/cubit/points_ledger_cubit.dart';
import 'package:masjid/feature/points/widgets/ledger_header.dart';
import 'package:masjid/feature/points/widgets/point_entry_tile.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/confirm_dialog.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Where a student's points came from.
class PointsLedgerPage extends StatelessWidget {
  const PointsLedgerPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  final int studentId;
  final String studentName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          PointsLedgerCubit(service: getIt(), studentId: studentId)..load(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: PageAppBar(
            title: studentName.isEmpty ? 'سجل النقاط' : 'نقاط $studentName',
          ),
          body: const _Ledger(),
        ),
      ),
    );
  }
}

class _Ledger extends StatelessWidget {
  const _Ledger();

  Future<void> _undo(BuildContext context, PointEntry entry) async {
    final cubit = context.read<PointsLedgerCubit>();
    final yes = await confirm(
      context,
      title: 'التراجع عن الخصم؟',
      message: 'تعود النقاط إلى رصيد الطالب.',
      yes: 'تراجع',
      no: 'إلغاء',
    );
    if (!yes) return;
    final result = await getIt<DeductionsService>().undo(entry.id);
    if (!cubit.isClosed) await cubit.refresh();
    if (!context.mounted) return;
    result.fold(
      (failure) => showFailure(context, failure),
      (balance) =>
          AppToast.success(context, 'تم التراجع. الرصيد الآن $balance'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PointsLedgerCubit, ListState<PointEntry>>(
      builder: (context, state) {
        final cubit = context.read<PointsLedgerCubit>();
        return ListStateView(
          state: state,
          onRefresh: cubit.refresh,
          onLoadMore: cubit.loadMore,
          loading: const Center(child: LoadingIndicator()),
          emptyText: 'لا توجد حركات نقاط في هذه الفترة',
          spacing: AppSpacing.sm,
          grouped: true,
          header: LedgerHeader(
            filter: cubit.filter,
            summary: cubit.summary,
            onChanged: cubit.filterBy,
          ),
          itemBuilder: (context, entry) => PointEntryTile(
            entry: entry,
            onUndo: entry.canUndo ? () => _undo(context, entry) : null,
          ),
        );
      },
    );
  }
}

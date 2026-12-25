import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/core/widgets/offline_notice.dart';
import 'package:masjid/feature/sync_center/presentation/cubit/sync_center_cubit.dart';
import 'package:masjid/feature/sync_center/widgets/op_card.dart';

/// Every save that left a form: waiting, refused, in conflict, or done.
class SyncCenterPage extends StatelessWidget {
  const SyncCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SyncCenterCubit(repository: getIt())..load(),
      child: BlocBuilder<SyncCenterCubit, SyncCenterState>(
        // The first tab to open depends on what is in the queue.
        buildWhen: (before, after) => before.ops == null && after.ops != null,
        builder: (context, state) => state.ops == null
            ? const Scaffold(body: Center(child: LoadingIndicator()))
            : _Tabs(initial: _firstTab(state)),
      ),
    );
  }

  static int _firstTab(SyncCenterState state) {
    if (state.conflicts.isNotEmpty) return 2;
    if (state.refused.isNotEmpty) return 1;
    return 0;
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.initial});

  final int initial;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SyncCenterCubit>().state;
    String count(String name, List<OutboxOp> ops) =>
        ops.isEmpty ? name : '$name (${ops.length})';
    return DefaultTabController(
      length: 4,
      initialIndex: initial,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColor.background,
          appBar: AppBar(
            title: const Text('مركز المزامنة'),
            actions: [
              IconButton(
                tooltip: 'مزامنة الآن',
                onPressed: state.busy
                    ? null
                    : context.read<SyncCenterCubit>().syncNow,
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColor.onPrimary,
              unselectedLabelColor: AppColor.onPrimary.withValues(alpha: 0.7),
              indicatorColor: AppColor.onPrimary,
              tabs: [
                Tab(text: count('بانتظار المزامنة', state.waiting)),
                Tab(text: count('فشلت', state.refused)),
                Tab(text: count('تعارضات', state.conflicts)),
                const Tab(text: 'تمت'),
              ],
            ),
          ),
          body: Column(
            children: [
              const _StatusLine(),
              Expanded(
                child: TabBarView(
                  children: [
                    _Ops(state.waiting, empty: 'لا شيء بانتظار الإرسال.'),
                    _Ops(state.refused, empty: 'لا توجد عمليات فاشلة.'),
                    _Ops(state.conflicts, empty: 'لا توجد تعارضات.'),
                    _Ops(state.done, empty: 'لم تُرسل أي عملية بعد.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine();

  @override
  Widget build(BuildContext context) {
    final engine = getIt<SyncEngine>();
    return ValueListenableBuilder(
      valueListenable: engine.status,
      builder: (context, status, _) {
        final updated = status.updatedAt;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (status.isExpiring(engine.now()))
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: NoticeStrip(
                    icon: Icons.warning_amber_rounded,
                    text:
                        'لديك عمليات مضى عليها أكثر من خمسة أيام. اتصل '
                        'بالإنترنت قريبًا: لا يقبل الخادم ما مضى عليه أسبوع.',
                  ),
                ),
              if (status.syncing)
                Text('جارٍ الإرسال...', style: AppTextStyle.bodyMd(context))
              else if (!status.online)
                const OfflineNotice()
              else if (updated != null)
                Text(
                  'آخر تحديث: ${agoLabel(updated, engine.now())}',
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: AppColor.onSurfaceVariant),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Ops extends StatelessWidget {
  const _Ops(this.ops, {required this.empty});

  final List<OutboxOp> ops;
  final String empty;

  @override
  Widget build(BuildContext context) {
    if (ops.isEmpty) {
      return Center(
        child: Text(
          empty,
          style: AppTextStyle.bodyLg(context).copyWith(color: AppColor.outline),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: ops.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => OpCard(key: ValueKey(ops[i].seq), op: ops[i]),
    );
  }
}

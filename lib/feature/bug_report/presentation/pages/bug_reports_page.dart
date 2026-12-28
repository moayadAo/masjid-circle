import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';
import 'package:masjid/feature/bug_report/presentation/cubit/bug_reports_cubit.dart';
import 'package:masjid/feature/bug_report/widgets/bug_report_card.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// «بلاغاتي»: what the user reported, and what became of it.
class BugReportsPage extends StatelessWidget {
  const BugReportsPage({super.key});

  Future<void> _write(BuildContext context) async {
    final cubit = context.read<BugReportsCubit>();
    await context.push(Routes.newBugReport);
    if (!cubit.isClosed) await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BugReportsCubit(repository: getIt())..load(),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: const PageAppBar(title: 'بلاغاتي'),
        body: BlocBuilder<BugReportsCubit, ListState<SentBugReport>>(
          builder: (context, state) {
            final cubit = context.read<BugReportsCubit>();
            return ListStateView(
              state: state,
              onRefresh: cubit.refresh,
              onLoadMore: cubit.loadMore,
              loading: const Center(child: LoadingIndicator()),
              emptyText: 'لم ترسل أي بلاغ بعد',
              spacing: AppSpacing.sm,
              grouped: true,
              // The last report stays clear of the button.
              padding: const EdgeInsets.all(AppSpacing.md).copyWith(bottom: 96),
              header: _DraftNotice(onOpen: () => _write(context)),
              itemBuilder: (_, report) => BugReportCard(report: report),
            );
          },
        ),
        floatingActionButton: Builder(
          builder: (context) => FloatingActionButton.extended(
            backgroundColor: context.colors.primary,
            foregroundColor: context.colors.onPrimary,
            onPressed: () => _write(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('بلاغ جديد'),
          ),
        ),
      ),
    ),
  );
}

/// A report the server does not have yet, or nothing.
class _DraftNotice extends StatefulWidget {
  const _DraftNotice({required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<_DraftNotice> createState() => _DraftNoticeState();
}

class _DraftNoticeState extends State<_DraftNotice> {
  final _draft = getIt<BugReportsRepository>().watchDraft();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _draft,
    builder: (context, snapshot) {
      final draft = snapshot.data;
      if (draft == null) return const SizedBox.shrink();
      return NoticeStrip(
        icon: draft.isWaiting
            ? Icons.schedule_send_outlined
            : Icons.edit_note_rounded,
        text: draft.isWaiting
            ? 'بلاغ بانتظار الاتصال، وسيُرسل وحده.'
            : 'لديك بلاغ لم يُرسل.',
        action: draft.isWaiting ? 'فتح' : 'إكمال',
        onAction: widget.onOpen,
      );
    },
  );
}

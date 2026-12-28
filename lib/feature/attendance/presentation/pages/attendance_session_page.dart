import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';
import 'package:masjid/feature/attendance/presentation/cubit/parents_notice_cubit.dart';
import 'package:masjid/feature/attendance/widgets/attendance_bottom_bar.dart';
import 'package:masjid/feature/attendance/widgets/attendance_header_widget.dart';
import 'package:masjid/feature/attendance/widgets/attendance_record_row_widget.dart';
import 'package:masjid/feature/attendance/widgets/attendance_session_page_shimmer.dart';
import 'package:masjid/feature/attendance/widgets/attendance_share/attendance_share_button.dart';
import 'package:masjid/feature/attendance/widgets/parents_notice_card.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/confirm_dialog.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/error_view.dart';

/// Marking the attendance of one session.
class AttendanceSessionPage extends StatelessWidget {
  const AttendanceSessionPage({super.key, required this.localId});

  final String localId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          AttendanceDetailCubit(repository: getIt(), localId: localId)..load(),
      child: const _AttendanceView(),
    );
  }
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView();

  void _onState(BuildContext context, AttendanceDetailState state) {
    final outcome = state.outcome;
    if (outcome != null) {
      final notice = state.parentsNotice;
      if (notice != null && notice.isShown) {
        _sayNotice(Overlay.of(context), notice);
      } else {
        showSaveOutcome(context, outcome, saved: 'تم حفظ سجل الحضور');
      }
      if (state.step == AttendanceStep.ready) {
        final message = outcome.refusalMessage;
        if (message != null) AppToast.error(context, message);
      }
    }
    if (state.step == AttendanceStep.saved ||
        state.step == AttendanceStep.discarded) {
      context.pop();
    }
  }

  /// Saved, and what follows from it. Stopping it is one press away for as
  /// long as the message is there, and on this page after that.
  void _sayNotice(OverlayState overlay, ParentsNotice notice) {
    final cubit = ParentsNoticeCubit(repository: getIt(), notice: notice);
    final text = 'حُفظ الحضور. ${notice.text(cubit.now())}';
    if (notice.state != ParentsNoticeState.scheduled) {
      unawaited(cubit.close());
      return AppToast.successOn(overlay, text);
    }
    AppToast.infoOn(
      overlay,
      text,
      action: (
        label: 'لا ترسل',
        onPressed: () async {
          await cubit.change(ParentsNoticeAction.hold);
          final failure = cubit.state.failure;
          if (overlay.mounted) {
            failure == null
                ? AppToast.infoOn(overlay, cubit.state.notice.text(cubit.now()))
                : AppToast.warningOn(overlay, failure.message);
          }
          await cubit.close();
        },
      ),
    );
  }

  Future<void> _leave(BuildContext context) async {
    final leave = await confirm(
      context,
      title: 'لديك تعديلات لم تُحفظ',
      message: 'إذا خرجت الآن فستضيع التعديلات التي أجريتها على الحضور.',
      yes: 'خروج دون حفظ',
      no: 'متابعة التعديل',
    );
    if (leave && context.mounted) context.pop();
  }

  Future<void> _discard(BuildContext context) async {
    final cubit = context.read<AttendanceDetailCubit>();
    final discard = await confirm(
      context,
      title: 'حذف هذه الجلسة؟',
      message: 'لم تُحفظ هذه الجلسة بعد. سيُحذف ما سجّلته من حضور فيها.',
      yes: 'حذف',
      no: 'إلغاء',
    );
    if (discard) await cubit.discardDraft();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttendanceDetailCubit, AttendanceDetailState>(
      listener: _onState,
      builder: (context, state) {
        final cubit = context.read<AttendanceDetailCubit>();
        final session = state.session;
        return PopScope(
          canPop:
              state.step != AttendanceStep.ready || !cubit.hasUnsavedChanges,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _leave(context);
          },
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              backgroundColor: context.colors.background,
              appBar: PageAppBar(
                title: 'تسجيل الحضور',
                actions: [
                  if (session != null && session.isDraft)
                    IconButton(
                      onPressed: () => _discard(context),
                      tooltip: 'حذف الجلسة',
                      icon: const Icon(Icons.delete_outline),
                    ),
                  if (session != null) AttendanceShareButton(session: session),
                ],
              ),
              body: switch ((session, state.loadFailure)) {
                (final session?, _) => AccessBuilder(
                  builder: (context, access) => _Marks(
                    session: session,
                    saving: state.step == AttendanceStep.saving,
                    canEdit:
                        session.canEdit && access.can('can_take_attendance'),
                  ),
                ),
                (null, final failure?) => SingleChildScrollView(
                  child: ErrorView(failure: failure, onRetry: cubit.load),
                ),
                _ => const AttendanceSessionPageShimmer(),
              },
            ),
          ),
        );
      },
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks({
    required this.session,
    required this.canEdit,
    required this.saving,
  });

  final AttendanceSessionModel session;
  final bool canEdit;
  final bool saving;

  /// One press instead of twenty-five. The marks it replaced come back with
  /// another.
  void _allPresent(BuildContext context) {
    final cubit = context.read<AttendanceDetailCubit>();
    final before = {for (final r in session.records) r.studentId: r.status};
    cubit.setMarks({for (final id in before.keys) id: 'present'});
    AppToast.info(
      context,
      'سُجّل الجميع حاضرين. غيّر من تأخر أو غاب.',
      action: (label: 'تراجع', onPressed: () => cubit.setMarks(before)),
    );
  }

  Widget? _notice(BuildContext context) {
    if (session.isLocked) {
      return const NoticeStrip(
        icon: Icons.lock_outline,
        text: 'هذه الجلسة مقفلة، ولا يمكن تعديلها.',
      );
    }
    return switch (session.sync) {
      SyncMark.synced => null,
      SyncMark.waiting => const NoticeStrip(
        icon: Icons.schedule_rounded,
        text: 'محفوظة على هذا الجهاز، وستُرسل عند عودة الاتصال.',
      ),
      SyncMark.refused => NoticeStrip(
        icon: Icons.error_outline_rounded,
        text: 'لم يقبل الخادم آخر حفظ لهذه الجلسة.',
        action: 'السبب',
        onAction: () => context.push(Routes.syncCenter),
      ),
      SyncMark.conflict => NoticeStrip(
        icon: Icons.compare_arrows_rounded,
        text: 'عدّل شخص آخر حضور بعض الطلاب. اختر القيمة الصحيحة أولًا.',
        action: 'اختيار',
        onAction: () => context.push(Routes.syncCenter),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AttendanceDetailCubit>();
    final records = session.sortedRecords;
    final notice = _notice(context);
    return Column(
      children: [
        AttendanceHeaderWidget(
          session: session,
          onAllPresent: canEdit && !saving ? () => _allPresent(context) : null,
        ),
        if (session.parentsNotice case final told?
            when notice == null && told.isShown)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: ParentsNoticeCard(notice: told, canChange: canEdit),
          ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: notice,
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            itemCount: records.length,
            separatorBuilder: (_, _) => const GroupLine(),
            itemBuilder: (context, i) => GroupPart(
              first: i == 0,
              last: i == records.length - 1,
              child: AttendanceRecordRowWidget(
                record: records[i],
                onStatusChanged: canEdit
                    ? (status) => cubit.mark(records[i].studentId, status)
                    : null,
              ),
            ),
          ),
        ),
        AttendanceBottomBar(
          session: session,
          saving: saving,
          onSave: canEdit ? cubit.save : null,
        ),
      ],
    );
  }
}

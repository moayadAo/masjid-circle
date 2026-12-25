import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/widgets/app_error_widget.dart';
import 'package:masjid/core/widgets/confirm_dialog.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/core/widgets/offline_notice.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';
import 'package:masjid/feature/attendance/widgets/attendance_header_widget.dart';
import 'package:masjid/feature/attendance/widgets/attendance_record_row_widget.dart';
import 'package:masjid/feature/attendance/widgets/attendance_session_page_shimmer.dart';
import 'package:masjid/feature/attendance/widgets/attendance_share/attendance_share_button.dart';
import 'package:masjid/routing/app_router.dart';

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
      showSaveOutcome(context, outcome, saved: 'تم حفظ سجل الحضور');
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
              backgroundColor: AppColor.background,
              appBar: AppBar(
                backgroundColor: AppColor.surfaceContainerLowest,
                elevation: 0,
                leading: const BackButton(color: AppColor.primary),
                title: Text(
                  'تسجيل الحضور',
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(color: AppColor.primary),
                ),
                actions: [
                  if (session != null && session.isDraft)
                    IconButton(
                      onPressed: () => _discard(context),
                      tooltip: 'حذف الجلسة',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColor.primary,
                      ),
                    ),
                  if (session != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.md,
                      ),
                      child: AttendanceShareButton(session: session),
                    ),
                ],
              ),
              body: switch ((session, state.loadFailure)) {
                (final session?, _) => _Marks(session: session),
                (null, final failure?) => AppErrorWidget(
                  message: failure.message,
                  onRetry: cubit.load,
                ),
                _ => const AttendanceSessionPageShimmer(),
              },
              floatingActionButton: AccessBuilder(
                builder: (context, access) =>
                    session == null ||
                        !session.canEdit ||
                        !access.can('can_take_attendance')
                    ? const SizedBox.shrink()
                    : _SaveButton(
                        saving: state.step == AttendanceStep.saving,
                        onPressed: cubit.save,
                      ),
              ),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.endFloat,
            ),
          ),
        );
      },
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saving, required this.onPressed});

  final bool saving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: saving ? null : onPressed,
      backgroundColor: AppColor.primaryContainer,
      foregroundColor: AppColor.onPrimary,
      icon: saving
          ? const LoadingIndicator(
              width: 20,
              height: 20,
              color: AppColor.onPrimary,
            )
          : const Icon(Icons.save_outlined),
      label: Text(
        'حفظ سجل الحضور',
        style: AppTextStyle.labelLg(context, AppColor.onPrimary, null),
      ),
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks({required this.session});

  final AttendanceSessionModel session;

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
    final records = session.sortedRecords;
    final notice = _notice(context);
    return Column(
      children: [
        AttendanceHeaderWidget(session: session),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: notice,
          ),
        _ColumnLabelsRow(),
        Expanded(
          child: AccessBuilder(
            builder: (context, access) => IgnorePointer(
              ignoring: !session.canEdit || !access.can('can_take_attendance'),
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  MediaQuery.of(context).padding.bottom + 72,
                ),
                itemCount: records.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) => AttendanceRecordRowWidget(
                  record: records[i],
                  onStatusChanged: (status) => context
                      .read<AttendanceDetailCubit>()
                      .mark(records[i].studentId, status),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Column labels ────────────────────────────────────────
class _ColumnLabelsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColor.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'الطالب',
              style: AppTextStyle.labelLg(context, AppColor.onPrimary, null),
            ),
          ),
          const Expanded(
            flex: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ColLabel(icon: Icons.check_circle_outline, label: 'حاضر'),
                _ColLabel(icon: Icons.schedule_outlined, label: 'متأخر'),
                _ColLabel(icon: Icons.cancel_outlined, label: 'غائب'),
                _ColLabel(icon: Icons.history_outlined, label: 'بعذر'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ColLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ColLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColor.onPrimary, size: AppIconSize.sm),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyle.labelLg(context, AppColor.onPrimary, 10),
        ),
      ],
    );
  }
}

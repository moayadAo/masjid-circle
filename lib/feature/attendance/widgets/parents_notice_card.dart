import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid/feature/attendance/presentation/cubit/parents_notice_cubit.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/failure_toast.dart';

/// One quiet line about what the parents will hear, with a way to send it now
/// and a way to stop it. The teacher need do neither.
class ParentsNoticeCard extends StatelessWidget {
  const ParentsNoticeCard({
    super.key,
    required this.notice,
    required this.canChange,
  });

  final ParentsNotice notice;
  final bool canChange;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ParentsNoticeCubit(repository: getIt(), notice: notice),
    child: BlocConsumer<ParentsNoticeCubit, ParentsNoticeViewState>(
      listenWhen: (_, now) => now.failure != null,
      listener: (context, state) => showFailure(context, state.failure!),
      builder: (context, state) => _Line(state: state, canChange: canChange),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.state, required this.canChange});

  final ParentsNoticeViewState state;
  final bool canChange;

  static const _actions = {
    ParentsNoticeState.scheduled: [
      (ParentsNoticeAction.send, 'أرسل الآن'),
      (ParentsNoticeAction.hold, 'لا ترسل'),
    ],
    ParentsNoticeState.held: [(ParentsNoticeAction.resume, 'إرسال الإشعار')],
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ParentsNoticeCubit>();
    final colors = context.colors;
    final notice = state.notice;
    final actions = canChange ? _actions[notice.state] ?? const [] : const [];
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.infoSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  switch (notice.state) {
                    ParentsNoticeState.sent => Icons.mark_chat_read_outlined,
                    ParentsNoticeState.held => Icons.notifications_off_outlined,
                    _ => Icons.schedule_send_outlined,
                  },
                  size: AppIconSize.sm,
                  color: colors.infoStrong,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    notice.text(cubit.now()),
                    style: AppTextStyle.bodyMd(
                      context,
                    ).copyWith(color: colors.infoStrong),
                  ),
                ),
              ],
            ),
            if (actions.isEmpty)
              const SizedBox(height: AppSpacing.xs)
            else
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final (action, label) in actions)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: colors.infoStrong,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: state.busy ? null : () => cubit.change(action),
                      child: Text(label),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

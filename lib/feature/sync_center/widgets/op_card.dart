import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/widgets/confirm_dialog.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/sync_center/presentation/cubit/sync_center_cubit.dart';
import 'package:masjid/feature/sync_center/widgets/conflict_values.dart';
import 'package:masjid/feature/sync_center/widgets/op_labels.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:share_plus/share_plus.dart';

/// One save, with what can still be done about it.
class OpCard extends StatelessWidget {
  const OpCard({super.key, required this.op});

  final OutboxOp op;

  static const _editable = {
    OpType.recitationCreate,
    OpType.recitationUpdate,
    OpType.juzExamCreate,
  };

  Future<void> _discard(BuildContext context) async {
    final cubit = context.read<SyncCenterCubit>();
    final yes = await confirm(
      context,
      title: 'حذف هذه العملية؟',
      message:
          'سيُحذف ما سجّلته من هذا الجهاز ولن يصل إلى الخادم. '
          'لا يمكن التراجع عن ذلك.',
      yes: 'حذف',
      no: 'إلغاء',
    );
    if (yes) await cubit.discard(op);
  }

  void _edit(BuildContext context) {
    if (op.type == OpType.juzExamCreate) {
      context.push(
        Routes.examForm,
        extra: ExamFormArgs.correct(
          ExamInput.fromJson(op.payload),
          studentName: op.studentName ?? '',
          circleName: op.circleName,
          replaces: op.entityId,
        ),
      );
      return;
    }
    final input = RecitationInput.fromJson(op.payload);
    context.push(
      Routes.recitationForm,
      extra: op.type == OpType.recitationUpdate
          ? RecitationFormArgs.edit(
              input,
              studentName: op.studentName ?? '',
              edits: RecitationRef.fromPayload(op.entityId, op.payload),
            )
          : RecitationFormArgs.correct(
              input,
              studentName: op.studentName ?? '',
              replaces: op.entityId,
            ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final cubit = context.read<SyncCenterCubit>();
    final reason = RefusalReason.parse(op.reason);
    final isAttendance =
        op.type == OpType.attendanceOpen || op.type == OpType.attendanceRecords;
    return switch (op.state) {
      OpState.conflict => [
        FilledButton(
          onPressed: () => cubit.keepMine(op),
          child: const Text('اعتماد قيمتي'),
        ),
        OutlinedButton(
          onPressed: () => cubit.keepServer(op),
          child: const Text('اعتماد قيمة الخادم'),
        ),
      ],
      OpState.rejected => [
        if (reason.canRetry)
          FilledButton(
            onPressed: () => cubit.retry(op),
            child: const Text('إعادة المحاولة'),
          ),
        if (reason.canEdit && _editable.contains(op.type))
          FilledButton(
            onPressed: () => _edit(context),
            child: const Text('تعديل'),
          ),
        if (isAttendance)
          OutlinedButton(
            onPressed: () =>
                context.push(Routes.attendanceSessionPath(op.entityId)),
            child: const Text('فتح الجلسة'),
          ),
        TextButton(
          onPressed: () =>
              SharePlus.instance.share(ShareParams(text: op.shareText)),
          child: const Text('مشاركة'),
        ),
        TextButton(
          onPressed: () => _discard(context),
          style: TextButton.styleFrom(foregroundColor: context.colors.danger),
          child: const Text('حذف'),
        ),
      ],
      _ => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground, fontSize: 13);
    final actions = _actions(context);
    final busy = context.select<SyncCenterCubit, bool>((c) => c.state.busy);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                op.icon,
                color: context.colors.primary,
                size: AppIconSize.sm,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  op.title,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(fontSize: 16),
                ),
              ),
              Text(timeLabel(op.createdAt), style: muted),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (op.subject.isNotEmpty)
            Text(op.subject, style: AppTextStyle.bodyMd(context)),
          if (op.content case final content?) Text(content, style: muted),
          if (op.state == OpState.rejected) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              op.refusalText,
              style: AppTextStyle.bodyMd(
                context,
              ).copyWith(color: context.colors.danger),
            ),
          ],
          if (op.state == OpState.conflict) ...[
            const SizedBox(height: AppSpacing.sm),
            ConflictValues(op: op),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            IgnorePointer(
              ignoring: busy,
              child: Opacity(
                opacity: busy ? 0.5 : 1,
                child: Wrap(spacing: AppSpacing.sm, children: actions),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/confirm_dialog.dart';
import 'package:masjid/core/widgets/failure_toast.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/routing/app_router.dart';

enum ExamAction {
  edit('تعديل'),
  delete('حذف');

  const ExamAction(this.label);
  final String label;

  /// Closed cycles are left to the management.
  static List<ExamAction> allowedFor(Exam exam, AccessContext access) => [
    if (exam.cycleId != null && exam.cycleId == access.cycleId) ...[
      if (exam.isAwqaf
          ? access.can('can_update_awqaf_exam')
          : access.can('can_update_juz_exam'))
        edit,
      if (access.can('can_delete_juz_exam') &&
          (!exam.isAwqaf || access.hasPermission('delete awqaf exams')))
        delete,
    ],
  ];
}

/// What the examiner may do with one exam.
class ExamActions extends StatelessWidget {
  const ExamActions({super.key, required this.exam, required this.cubit});

  final Exam exam;
  final ExamsCubit cubit;

  Future<void> _edit(BuildContext context) async {
    final saved = await context.push<bool>(
      Routes.examForm,
      extra: ExamFormArgs.edit(exam),
    );
    if (saved == true && !cubit.isClosed) await cubit.refresh();
  }

  Future<void> _delete(BuildContext context) async {
    final yes = await confirm(
      context,
      title: 'حذف هذا الاختبار؟',
      message: 'ستُحذف نقاطه من رصيد الطالب أيضًا.',
      yes: 'حذف',
      no: 'إلغاء',
    );
    if (!yes) return;
    final failure = await cubit.delete(exam);
    if (!context.mounted) return;
    failure == null
        ? AppToast.success(context, 'تم حذف الاختبار')
        : showFailure(context, failure);
  }

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) {
      final actions = ExamAction.allowedFor(exam, access);
      if (actions.isEmpty) return const SizedBox.shrink();
      return PopupMenuButton<ExamAction>(
        tooltip: 'خيارات الاختبار',
        icon: const Icon(
          Icons.more_vert_rounded,
          color: AppColor.onSurfaceVariant,
        ),
        itemBuilder: (_) => [
          for (final action in actions)
            PopupMenuItem(value: action, child: Text(action.label)),
        ],
        onSelected: (action) => switch (action) {
          ExamAction.edit => _edit(context),
          ExamAction.delete => _delete(context),
        },
      );
    },
  );
}

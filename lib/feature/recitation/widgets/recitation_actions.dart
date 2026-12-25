import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/confirm_dialog.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/shared/models/recitation_model.dart';

enum _Action { edit, delete }

/// What the user may do with one recitation. Nothing, for most of them.
class RecitationActions extends StatelessWidget {
  const RecitationActions({
    super.key,
    required this.recitation,
    required this.cubit,
  });

  final RecitationModel recitation;
  final RecitationsCubit cubit;

  void _edit(BuildContext context) => context.push(
    Routes.recitationForm,
    extra: RecitationFormArgs.edit(
      RecitationInput.of(recitation, cycleId: UserSession.cycleId!),
      studentName: recitation.studentName ?? '',
      edits: recitation.ref,
    ),
  );

  Future<void> _delete(BuildContext context) async {
    final yes = await confirm(
      context,
      title: 'حذف هذا التسميع؟',
      message: 'ستُحذف نقاطه من رصيد الطالب أيضًا.',
      yes: 'حذف',
      no: 'إلغاء',
    );
    if (!yes) return;
    final outcome = await cubit.delete(recitation);
    if (!context.mounted) return;
    showSaveOutcome(context, outcome, saved: 'تم حذف التسميع');
    if (outcome.refusalMessage case final message?) {
      AppToast.error(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Its last save is still in question. That comes first.
    if (recitation.sync == SyncMark.refused ||
        recitation.sync == SyncMark.conflict) {
      return TextButton(
        onPressed: () => context.push(Routes.syncCenter),
        child: const Text('معالجة'),
      );
    }
    return AccessBuilder(
      builder: (context, access) {
        final mayChange = cubit.mayChange(recitation);
        final actions = [
          if (mayChange && access.can('can_update_recitation'))
            const PopupMenuItem(value: _Action.edit, child: Text('تعديل')),
          if (mayChange && access.can('can_delete_recitation'))
            const PopupMenuItem(value: _Action.delete, child: Text('حذف')),
        ];
        if (actions.isEmpty) return const SizedBox.shrink();
        return PopupMenuButton<_Action>(
          tooltip: 'خيارات التسميع',
          icon: const Icon(
            Icons.more_vert_rounded,
            color: AppColor.onSurfaceVariant,
          ),
          itemBuilder: (_) => actions,
          onSelected: (action) => switch (action) {
            _Action.edit => _edit(context),
            _Action.delete => _delete(context),
          },
        );
      },
    );
  }
}

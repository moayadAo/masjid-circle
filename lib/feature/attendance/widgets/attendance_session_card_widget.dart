import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/core/widgets/sync_mark_chip.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/status_chip.dart';

/// One earlier lesson in the list of a circle.
class AttendanceSessionCardWidget extends StatelessWidget {
  const AttendanceSessionCardWidget({
    super.key,
    required this.session,
    required this.onTap,
  });

  final AttendanceSessionModel session;
  final VoidCallback onTap;

  Widget _status(AppColors colors) => switch (session.status) {
    'submitted' => StatusChip(
      label: 'تم التسليم',
      background: colors.successSurface,
      foreground: colors.successStrong,
    ),
    'draft' => StatusChip(
      label: session.isDraft ? 'لم تُحفظ بعد' : 'مسودة',
      background: colors.warningSurface,
      foreground: colors.warningStrong,
    ),
    'locked' => const StatusChip(
      label: 'مقفلة',
      icon: Icons.lock_outline_rounded,
    ),
    final other => StatusChip(label: other),
  };

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppRow(
          title: shownDay(session.date),
          lines: [
            ?session.openedBy,
            if (session.notes?.trim() case final notes? when notes.isNotEmpty)
              notes,
          ],
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [_status(context.colors), const OpensMark()],
          ),
        ),
        if (session.sync != SyncMark.synced)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              12,
            ),
            child: SyncMarkChip(mark: session.sync),
          ),
      ],
    ),
  );
}

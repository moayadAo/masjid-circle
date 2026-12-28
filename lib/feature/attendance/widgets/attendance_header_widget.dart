import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// The day of the session, and the quickest way to mark it.
class AttendanceHeaderWidget extends StatelessWidget {
  const AttendanceHeaderWidget({
    super.key,
    required this.session,
    this.onAllPresent,
  });

  final AttendanceSessionModel session;

  /// Null when the marks can only be read.
  final VoidCallback? onAllPresent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shownDay(session.date), style: AppTextStyle.title(context)),
              Text(
                [
                  arabicCount(
                    session.records.length,
                    one: 'طالب واحد',
                    two: 'طالبان',
                    few: 'طلاب',
                    many: 'طالبًا',
                  ),
                  ?session.openedBy,
                ].join('، '),
                style: AppTextStyle.caption(context),
              ),
            ],
          ),
        ),
        if (onAllPresent != null) ...[
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: onAllPresent,
            icon: const Icon(Icons.done_all_rounded, size: AppIconSize.sm),
            label: const Text('الكل حاضر'),
          ),
        ],
      ],
    ),
  );
}

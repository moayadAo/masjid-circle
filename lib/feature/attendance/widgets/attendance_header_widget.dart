import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';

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
              Text(
                ltr(session.date),
                style: AppTextStyle.bodyLg(
                  context,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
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
                style: AppTextStyle.bodyMd(
                  context,
                ).copyWith(color: context.colors.mutedForeground, fontSize: 14),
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

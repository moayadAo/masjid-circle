import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/shared/ui/attendance_style.dart';

/// How many of each status, always in sight, and the save.
class AttendanceBottomBar extends StatelessWidget {
  const AttendanceBottomBar({
    super.key,
    required this.session,
    required this.saving,
    required this.onSave,
  });

  final AttendanceSessionModel session;
  final bool saving;

  /// Null when the marks can only be read.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                for (final style in AttendanceStyle.values)
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        children: [
                          Text(
                            '${session.countOf(style.name)}',
                            style: AppTextStyle.labelLg(
                              context,
                              style.foreground(context.colors),
                              18,
                            ),
                          ),
                          Text(
                            style.label,
                            style: AppTextStyle.labelLg(
                              context,
                              context.colors.mutedForeground,
                              12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (onSave != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'حفظ الحضور',
                loading: saving,
                onPressed: onSave,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

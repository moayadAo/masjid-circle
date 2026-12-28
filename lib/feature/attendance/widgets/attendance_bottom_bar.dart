import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/attendance_bar.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/widgets/app_button.dart';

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
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AttendanceBar(
              showZeros: true,
              counts: {
                for (final style in AttendanceStyle.values)
                  style: session.countOf(style.name),
              },
            ),
            if (onSave != null) ...[
              const SizedBox(height: AppSpacing.md),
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

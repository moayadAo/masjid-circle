import 'package:masjid/core/constant/export_theme_files.dart';

/// How each attendance status looks and is called on a button.
enum AttendanceStyle {
  present(
    'حاضر',
    Icons.check_circle_outline_rounded,
    AppColor.present,
    AppColor.onPresent,
  ),
  late('متأخر', Icons.schedule_rounded, AppColor.late, AppColor.onLate),
  absent('غائب', Icons.cancel_outlined, AppColor.absent, AppColor.onAbsent),
  excused(
    'بعذر',
    Icons.event_available_outlined,
    AppColor.excused,
    AppColor.onExcused,
  );

  const AttendanceStyle(
    this.label,
    this.icon,
    this.background,
    this.foreground,
  );

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
}

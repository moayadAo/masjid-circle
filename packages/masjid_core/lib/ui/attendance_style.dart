import 'package:masjid_core/constant/export_theme_files.dart';

/// How each attendance status looks and is called on a button.
enum AttendanceStyle {
  present('حاضر', Icons.check_circle_outline_rounded),
  late('متأخر', Icons.schedule_rounded),
  absent('غائب', Icons.cancel_outlined),
  excused('بعذر', Icons.event_available_outlined);

  const AttendanceStyle(this.label, this.icon);

  final String label;
  final IconData icon;

  Color background(AppColors colors) => switch (this) {
    present => colors.successSurface,
    late => colors.warningSurface,
    absent => colors.dangerSurface,
    excused => colors.infoSurface,
  };

  Color foreground(AppColors colors) => switch (this) {
    present => colors.successStrong,
    late => colors.warningStrong,
    absent => colors.dangerStrong,
    excused => colors.infoStrong,
  };
}

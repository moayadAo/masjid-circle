import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/status_chip.dart';

/// Whether a student is still active in the mosque, or in their circle.
class StudentStatusBadge extends StatelessWidget {
  const StudentStatusBadge({super.key, required this.status});

  /// `active`, `inactive` or `archived`; for a circle also `transferred` and
  /// `withdrawn`.
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, background, color) = switch (status) {
      'active' => (
        'نشط',
        AppColor.secondaryContainer,
        AppColor.onSecondaryContainer,
      ),
      'inactive' => (
        'غير نشط',
        AppColor.surfaceVariant,
        AppColor.onSurfaceVariant,
      ),
      'transferred' => (
        'منقول',
        AppColor.surfaceVariant,
        AppColor.onSurfaceVariant,
      ),
      'withdrawn' => (
        'منسحب',
        AppColor.surfaceVariant,
        AppColor.onSurfaceVariant,
      ),
      'archived' => (
        'مؤرشف',
        AppColor.surfaceVariant,
        AppColor.onSurfaceVariant,
      ),
      _ => (status, AppColor.surfaceVariant, AppColor.onSurfaceVariant),
    };
    return StatusChip(label: label, background: background, foreground: color);
  }
}

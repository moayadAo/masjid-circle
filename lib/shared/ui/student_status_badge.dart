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
        context.colors.primarySurface,
        context.colors.primaryStrong,
      ),
      'inactive' => (
        'غير نشط',
        context.colors.muted,
        context.colors.mutedForeground,
      ),
      'transferred' => (
        'منقول',
        context.colors.muted,
        context.colors.mutedForeground,
      ),
      'withdrawn' => (
        'منسحب',
        context.colors.muted,
        context.colors.mutedForeground,
      ),
      'archived' => (
        'مؤرشف',
        context.colors.muted,
        context.colors.mutedForeground,
      ),
      _ => (status, context.colors.muted, context.colors.mutedForeground),
    };
    return StatusChip(label: label, background: background, foreground: color);
  }
}

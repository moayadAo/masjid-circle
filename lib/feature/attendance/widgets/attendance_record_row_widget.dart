import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/labels.dart';

/// One student, with a button for each status.
class AttendanceRecordRowWidget extends StatelessWidget {
  const AttendanceRecordRowWidget({
    super.key,
    required this.record,
    required this.onStatusChanged,
  });

  final AttendanceRecordModel record;

  /// Null when the marks can only be read.
  final ValueChanged<String>? onStatusChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      12,
      AppSpacing.md,
      AppSpacing.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(record.studentName, style: AppTextStyle.row(context)),
        const SizedBox(height: AppSpacing.sm),
        // One track, because it is one question with four answers.
        Material(
          color: context.colors.muted,
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (final style in AttendanceStyle.values)
                Expanded(
                  child: _StatusButton(
                    // Read aloud. Beside the name, the short word is enough.
                    semanticLabel:
                        '${record.studentName}، ${attendanceLabel(style.name)}',
                    style: style,
                    selected: record.status == style.name,
                    onTap: onStatusChanged == null
                        ? null
                        : () => onStatusChanged!(style.name),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.semanticLabel,
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final String semanticLabel;
  final AttendanceStyle style;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.card
        : context.colors.mutedForeground;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        // The strong colour: a whole class is checked from arm's length.
        color: selected
            ? style.foreground(context.colors)
            : context.colors.muted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(style.icon, size: AppIconSize.sm, color: color),
                  Text(
                    style.label,
                    maxLines: 1,
                    style: AppTextStyle.labelLg(context, color, 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

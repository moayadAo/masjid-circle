import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/app_card.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/ui/attendance_style.dart';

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
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.sm,
      AppSpacing.sm,
      AppSpacing.sm,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            record.studentName,
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final (i, style) in AttendanceStyle.values.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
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
          ],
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
        ? style.foreground(context.colors)
        : context.colors.mutedForeground;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected
            ? style.background(context.colors)
            : context.colors.muted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: selected
              ? BorderSide(color: style.foreground(context.colors), width: 1.5)
              : BorderSide.none,
        ),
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

import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/attendance_style.dart';

/// How many of each status, as parts of one bar with the numbers below it.
class AttendanceBar extends StatelessWidget {
  const AttendanceBar({
    super.key,
    required this.counts,
    this.showZeros = false,
  });

  final Map<AttendanceStyle, int> counts;

  /// Keeps every number in its place while they change.
  final bool showZeros;

  int _of(AttendanceStyle style) => counts[style] ?? 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xs),
          child: SizedBox(
            height: 8,
            child: ColoredBox(
              color: context.colors.muted,
              child: Row(
                children: [
                  for (final style in AttendanceStyle.values)
                    if (_of(style) > 0)
                      Expanded(
                        flex: _of(style),
                        child: Container(
                          margin: const EdgeInsetsDirectional.only(end: 2),
                          color: style.foreground(context.colors),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          for (final style in AttendanceStyle.values)
            if (showZeros || _of(style) > 0)
              _Count(style: style, count: _of(style)),
        ],
      ),
    ],
  );
}

class _Count extends StatelessWidget {
  const _Count({required this.style, required this.count});

  final AttendanceStyle style;
  final int count;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          style.icon,
          size: AppIconSize.xs,
          color: style.foreground(context.colors),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '${style.label}: $count',
          style: AppTextStyle.labelLg(
            context,
            style.foreground(context.colors),
            14,
          ),
        ),
      ],
    ),
  );
}

import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/ui/attendance_bar.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/figure_card.dart';
import 'package:masjid_core/ui/labels.dart';

/// «من 2026-12-01 إلى 2026-12-24»
String periodText(PeriodDays days) => days.from == days.to
    ? 'يوم ${ltr(days.from)}'
    : 'من ${ltr(days.from)} إلى ${ltr(days.to)}';

/// The same days on the screen, as people say them.
String shownPeriod(PeriodDays days) => days.from == days.to
    ? shownDay(days.from)
    : 'من ${shownDay(days.from)} إلى ${shownDay(days.to)}';

/// Attendance as a share, and what the share is made of.
class AttendanceFigure extends StatelessWidget {
  const AttendanceFigure({
    super.key,
    required this.counts,
    this.more = const [],
  });

  final AttendanceCounts counts;
  final List<Widget> more;

  @override
  Widget build(BuildContext context) => FigureCard(
    title: 'الحضور',
    figure: counts.isEmpty ? null : counts.rateLabel,
    children: [
      if (counts.isEmpty)
        Text('لم يُسجَّل حضور', style: AppTextStyle.caption(context))
      else
        AttendanceBar(
          counts: {
            AttendanceStyle.present: counts.present,
            AttendanceStyle.late: counts.late,
            AttendanceStyle.absent: counts.absent,
            AttendanceStyle.excused: counts.excused,
          },
        ),
      ...more,
    ],
  );
}

/// How well the pages were recited: a bar, and the numbers in words.
class PagesByRating extends StatelessWidget {
  const PagesByRating({super.key, required this.pages});

  final Map<String, num> pages;

  /// Strong enough to be told apart as a line, without a word on it.
  static Color _color(AppColors colors, String rating) => switch (rating) {
    'excellent' => colors.accent,
    'very_good' => colors.primary,
    'failed' => colors.dangerStrong,
    _ => colors.mutedForeground,
  };

  @override
  Widget build(BuildContext context) {
    final some = pages.entries.where((e) => e.value > 0).toList();
    if (some.isEmpty) {
      return Text(
        'لا توجد صفحات في هذه الفترة',
        style: AppTextStyle.caption(context),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: SizedBox(
              height: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final MapEntry(:key, :value) in some)
                    Expanded(
                      // Pages may be halves, a flex may not.
                      flex: (value * 100).round(),
                      child: ColoredBox(color: _color(context.colors, key)),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            for (final MapEntry(:key, :value) in pages.entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _color(context.colors, key),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '${ratingLabel(key)}: ${plainNumber(value)}',
                    style: AppTextStyle.caption(context),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

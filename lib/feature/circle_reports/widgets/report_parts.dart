import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/ui/rating_badge.dart';

/// «من 2026-12-01 إلى 2026-12-24»
String periodText(PeriodDays days) => days.from == days.to
    ? 'يوم ${ltr(days.from)}'
    : 'من ${ltr(days.from)} إلى ${ltr(days.to)}';

/// «حاضر 3، متأخر 1، غائب 4، بعذر 2», leaving out what never happened.
String attendanceText(AttendanceCounts counts) => counts.isEmpty
    ? 'لم يُسجَّل حضور'
    : [
        for (final (label, n) in [
          ('حاضر', counts.present),
          ('متأخر', counts.late),
          ('غائب', counts.absent),
          ('بعذر', counts.excused),
        ])
          if (n > 0) '$label $n',
      ].join('، ');

/// A white block with a title.
class ReportSection extends StatelessWidget {
  const ReportSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyle.headlineMd(context).copyWith(fontSize: 17),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...children,
      ],
    ),
  );
}

/// One number of the report.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.value,
    required this.label,
    this.detail,
    this.selected = false,
    this.onTap,
  });

  final String value;
  final String label;
  final String? detail;
  final bool selected;

  /// Set when the card narrows the list below.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    selected: selected,
    child: Material(
      color: selected ? context.colors.primarySurface : context.colors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTextStyle.headlineMd(
                  context,
                ).copyWith(color: context.colors.primary, fontSize: 26),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyle.labelLg(context, null, 14),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.filter_list_rounded,
                      size: AppIconSize.sm,
                      color: context.colors.mutedForeground,
                    ),
                ],
              ),
              if (detail case final detail?)
                Text(
                  detail,
                  style: AppTextStyle.bodyMd(context).copyWith(
                    color: context.colors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Cards two by two, each pair as high as its higher one.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < cards.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[i]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i + 1 < cards.length
                      ? cards[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// How well the pages were recited: a bar, and the numbers in words.
class PagesByRating extends StatelessWidget {
  const PagesByRating({super.key, required this.pages});

  final Map<String, num> pages;

  @override
  Widget build(BuildContext context) {
    final some = pages.entries.where((e) => e.value > 0).toList();
    if (some.isEmpty) {
      return Text(
        'لا توجد صفحات في هذه الفترة',
        style: AppTextStyle.bodyMd(
          context,
        ).copyWith(color: context.colors.mutedForeground),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              height: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final MapEntry(:key, :value) in some)
                    Expanded(
                      // Pages may be halves, a flex may not.
                      flex: (value * 100).round(),
                      child: ColoredBox(
                        color: ratingColors(context.colors, key).$2,
                      ),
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
                      color: ratingColors(context.colors, key).$2,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '${ratingLabel(key)} ${plainNumber(value)}',
                    style: AppTextStyle.bodyMd(context).copyWith(fontSize: 13),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

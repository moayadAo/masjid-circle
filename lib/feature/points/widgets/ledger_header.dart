import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid/feature/points/widgets/points_chip.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/date_range_sheet.dart';
import 'package:masjid_core/widgets/filter_button.dart';

/// The filter of a ledger, and what the filtered rows add up to.
class LedgerHeader extends StatelessWidget {
  const LedgerHeader({
    super.key,
    required this.filter,
    required this.summary,
    required this.onChanged,
  });

  final LedgerFilter filter;
  final LedgerSummary? summary;
  final ValueChanged<LedgerFilter> onChanged;

  void _pickDates(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DateRangeSheet(
      initialFromDate: filter.from,
      initialToDate: filter.to,
      onApply: (from, to) => onChanged(filter.withDates(from, to)),
      onClear: () => onChanged(filter.withDates(null, null)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary != null) _Totals(filter: filter, summary: summary),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            // Only where the year and the cycle are two different balances.
            AccessBuilder(
              builder: (_, access) => access.pointsYearId == null
                  ? const SizedBox.shrink()
                  : SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: false, label: Text('السنة')),
                        ButtonSegment(value: true, label: Text('هذه الدورة')),
                      ],
                      selected: {filter.onlyCycle},
                      onSelectionChanged: (choice) =>
                          onChanged(filter.withScope(onlyCycle: choice.single)),
                    ),
            ),
            FilterButton(
              isActive: filter.hasDates,
              onTap: () => _pickDates(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              for (final type in PointType.values)
                FilterChip(
                  label: Text(type.label),
                  selected: filter.types.contains(type),
                  onSelected: (_) => onChanged(filter.toggled(type)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.filter, required this.summary});

  final LedgerFilter filter;
  final LedgerSummary summary;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.bodyMd(context);
    final narrowed = filter.hasDates || filter.types.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                narrowed ? 'مجموع المعروض' : summary.scope.label,
                style: AppTextStyle.labelLg(context, null, 15),
              ),
            ),
            PointsChip(points: summary.total),
          ],
        ),
        if (summary.carriedIn != 0)
          Text(
            'منها ${summary.carriedIn} مرحّلة من السنة السابقة',
            style: style,
          ),
        Wrap(
          spacing: AppSpacing.md,
          children: [
            for (final type in PointType.values)
              if (summary.byType[type.code] case final points? when points != 0)
                Text.rich(
                  TextSpan(
                    text: '${type.label} ',
                    children: [
                      // Keeps the minus on the left of the number.
                      TextSpan(text: '\u2066$points\u2069'),
                    ],
                  ),
                  style: style.copyWith(color: context.colors.mutedForeground),
                ),
          ],
        ),
      ],
    );
  }
}

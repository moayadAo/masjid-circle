import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/period/report_period.dart';
import 'package:masjid_core/widgets/bottom_sheet_frame.dart';
import 'package:masjid_core/widgets/date_range_sheet.dart';

/// Chooses the days a report is about.
class PeriodChips extends StatelessWidget {
  const PeriodChips({
    super.key,
    required this.period,
    required this.onChanged,
    this.presets = PeriodPreset.values,
  });

  final ReportPeriod period;
  final ValueChanged<ReportPeriod> onChanged;
  final List<PeriodPreset> presets;

  Future<void> _choose(BuildContext context, PeriodPreset preset) async {
    if (preset != PeriodPreset.custom) {
      return onChanged(ReportPeriod.of(preset, DateTime.now()));
    }
    final custom = await showFormSheet<ReportPeriod>(
      context,
      (_) => _CustomPeriodSheet(period: period),
    );
    if (custom != null && context.mounted) onChanged(custom);
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      for (final preset in presets)
        ChoiceChip(
          label: Text(preset.label),
          selected: preset == period.preset,
          onSelected: (_) => _choose(context, preset),
        ),
    ],
  );
}

class _CustomPeriodSheet extends StatefulWidget {
  const _CustomPeriodSheet({required this.period});

  final ReportPeriod period;

  @override
  State<_CustomPeriodSheet> createState() => _CustomPeriodSheetState();
}

class _CustomPeriodSheetState extends State<_CustomPeriodSheet> {
  late String? _from = widget.period.from;
  late String? _to = widget.period.to;

  @override
  Widget build(BuildContext context) => BottomSheetFrame(
    title: 'فترة التقرير',
    subtitle: 'دون تاريخ بداية يبدأ التقرير من أول الدورة',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DateRangeFields(
          from: _from,
          to: _to,
          onChanged: (from, to) => setState(() {
            _from = from;
            _to = to;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _from == null && _to == null
              ? null
              : () => Navigator.pop(context, ReportPeriod.custom(_from, _to)),
          child: const Text('عرض التقرير'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
      ],
    ),
  );
}

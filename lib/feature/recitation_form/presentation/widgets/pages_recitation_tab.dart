import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/counter_field.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/half_page_control.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/range_summary.dart';
import 'package:masjid/shared/quran/page_range.dart';

class PagesRecitationTab extends StatelessWidget {
  const PagesRecitationTab({
    super.key,
    required this.range,
    required this.onChanged,
    this.errors = const {},
  });

  final PageRange range;
  final ValueChanged<PageRange> onChanged;
  final Map<String, String> errors;

  /// One page has one question: all of it, or which half. Two pages have one
  /// question each, about where to start and where to stop.
  Widget _halfOfOnePage() => HalfPageControl(
    options: const {
      null: 'كاملة',
      PageHalf.first: 'النصف الأول',
      PageHalf.second: 'النصف الثاني',
    },
    selected: range.onlyHalf,
    onChanged: (half) => onChanged(range.withOnlyHalf(half)),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldErrorSlot(
          error: errors['from_page'],
          child: CounterField(
            label: 'من صفحة',
            value: range.from,
            max: PageRange.lastPage,
            onChanged: (page) => onChanged(range.withPages(from: page)),
          ),
        ),
        if (!range.isOnePage && PageRange.allowsHalf(range.from))
          FieldErrorSlot(
            error: errors['from_half'],
            child: HalfPageControl(
              options: const {
                null: 'من أول الصفحة',
                PageHalf.second: 'من النصف الثاني',
              },
              selected: range.fromHalf,
              onChanged: (half) =>
                  onChanged(range.withHalves(from: half, to: range.toHalf)),
            ),
          ),
        AppSpacing.md.sbH,
        FieldErrorSlot(
          error: errors['to_page'],
          child: CounterField(
            label: 'إلى صفحة',
            value: range.to,
            max: PageRange.lastPage,
            onChanged: (page) => onChanged(range.withPages(to: page)),
          ),
        ),
        if (PageRange.allowsHalf(range.to))
          FieldErrorSlot(
            error:
                errors['to_half'] ??
                (range.isOnePage ? errors['from_half'] : null),
            child: range.isOnePage
                ? _halfOfOnePage()
                : HalfPageControl(
                    options: const {
                      null: 'حتى آخر الصفحة',
                      PageHalf.first: 'حتى النصف الأول',
                    },
                    selected: range.toHalf,
                    onChanged: (half) => onChanged(
                      range.withHalves(from: range.fromHalf, to: half),
                    ),
                  ),
          ),
        RangeSummary(
          text: range.isValid ? 'المقدار: ${range.countLabel}' : null,
          problem: 'صفحة النهاية قبل صفحة البداية',
        ),
      ],
    );
  }
}

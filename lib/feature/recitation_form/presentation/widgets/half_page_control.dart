import 'package:masjid/shared/quran/page_range.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// Chooses between a whole page and a part of it. Null is the whole page.
class HalfPageControl extends StatelessWidget {
  const HalfPageControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final Map<PageHalf?, String> options;
  final PageHalf? selected;
  final ValueChanged<PageHalf?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SegmentedButton<PageHalf?>(
          showSelectedIcon: false,
          segments: [
            for (final option in options.entries)
              ButtonSegment(
                value: option.key,
                label: Text(option.value, textAlign: TextAlign.center),
              ),
          ],
          selected: {selected},
          onSelectionChanged: (choice) => onChanged(choice.single),
        ),
      ),
    );
  }
}

import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/counter_field.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/range_summary.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/surah_recitation_tab.dart';

class AyahsRecitationTab extends StatelessWidget {
  const AyahsRecitationTab({
    super.key,
    required this.surah,
    required this.from,
    required this.to,
    required this.onSurahTap,
    required this.onChanged,
    this.errors = const {},
  });

  final SurahModel? surah;
  final int from;
  final int to;
  final VoidCallback onSurahTap;
  final void Function({int? from, int? to}) onChanged;
  final Map<String, String> errors;

  @override
  Widget build(BuildContext context) {
    final surah = this.surah;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldErrorSlot(
          error: errors['surah_id'],
          child: SurahRecitationTab(selectedSurah: surah, onTap: onSurahTap),
        ),
        // The number of ayahs is not known before the surah is.
        if (surah != null) ...[
          AppSpacing.md.sbH,
          FieldErrorSlot(
            error: errors['from_ayah'],
            child: CounterField(
              label: 'من الآية',
              value: from,
              max: surah.versesCount,
              onChanged: (ayah) => onChanged(from: ayah),
            ),
          ),
          AppSpacing.md.sbH,
          FieldErrorSlot(
            error: errors['to_ayah'],
            child: CounterField(
              label: 'إلى الآية',
              value: to,
              max: surah.versesCount,
              onChanged: (ayah) => onChanged(to: ayah),
            ),
          ),
          RangeSummary(
            text: from > to
                ? null
                : 'المقدار: ${arabicCount(to - from + 1, one: 'آية واحدة', two: 'آيتان', few: 'آيات', many: 'آية')}',
            problem: 'آية النهاية قبل آية البداية',
          ),
        ],
      ],
    );
  }
}

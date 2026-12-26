import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// One of the thirty juz.
class JuzDropdown extends StatelessWidget {
  const JuzDropdown({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    hint: const Text('اختر الجزء'),
    items: [
      for (var juz = 1; juz <= 30; juz++)
        DropdownMenuItem(value: juz, child: Text('الجزء $juz')),
    ],
    onChanged: (juz) {
      if (juz != null) onChanged(juz);
    },
  );
}

class ExamDateField extends StatelessWidget {
  const ExamDateField({
    super.key,
    required this.value,
    required this.today,
    required this.onChanged,
  });

  final DateTime value;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: value.isAfter(today) ? today : value,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => _pick(context),
    icon: const Icon(Icons.calendar_today_rounded, size: AppIconSize.sm),
    label: Text(isoDate(value)),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      alignment: AlignmentDirectional.centerStart,
    ),
  );
}

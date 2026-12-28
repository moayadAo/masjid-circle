import 'package:masjid_core/constant/export_theme_files.dart';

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

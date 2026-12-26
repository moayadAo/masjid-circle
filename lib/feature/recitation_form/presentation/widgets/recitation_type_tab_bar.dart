import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// What was recited: whole surahs, verses or pages.
class RecitationTypeTabBar extends StatelessWidget {
  const RecitationTypeTabBar({
    super.key,
    required this.selectedTab,
    required this.onChanged,
  });

  final RecitationFormTab selectedTab;
  final ValueChanged<RecitationFormTab> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<RecitationFormTab>(
    showSelectedIcon: false,
    segments: [
      for (final tab in RecitationFormTab.values)
        ButtonSegment(value: tab, label: Text(tab.label)),
    ],
    selected: {selectedTab},
    onSelectionChanged: (choice) => onChanged(choice.single),
  );
}

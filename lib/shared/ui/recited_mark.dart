import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/page_mark.dart';

/// The page of the mushaf beside a recitation.
class RecitedMark extends StatelessWidget {
  const RecitedMark({super.key, required this.recitation});

  final RecitationModel recitation;

  @override
  Widget build(BuildContext context) => switch (recitation.pages) {
    final pages? => PageMark(from: pages.from, to: pages.to),
    null => const PageMark.unnumbered(),
  };
}

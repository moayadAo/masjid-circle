import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/quran/surah_name_lookup.dart';

/// A recitation in words, the same on every screen.
extension RecitationLabels on RecitationModel {
  /// What was recited, or null when the record does not say.
  String? get rangeLabel {
    final surah = surahId == null
        ? null
        : 'سورة ${SurahNameLookup.nameOf(surahId)}';
    return switch (recitationType) {
      'pages' => pages?.label,
      'ayah_range' => '$surah، الآيات $fromAyah إلى $toAyah',
      _ => surah,
    };
  }
}

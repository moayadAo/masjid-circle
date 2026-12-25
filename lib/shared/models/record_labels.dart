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
      'pages' when fromPage == null => null,
      'pages' when fromPage == toPage => 'صفحة $fromPage',
      'pages' => 'من صفحة $fromPage إلى $toPage',
      'ayah_range' => '$surah، الآيات $fromAyah إلى $toAyah',
      _ => surah,
    };
  }
}

String ratingLabel(String rating) => switch (rating) {
  'excellent' => 'ممتاز',
  'very_good' => 'جيد جداً',
  'good' => 'جيد',
  'failed' => 'لم ينجح',
  _ => 'غير محدد',
};

String attendanceLabel(String status) => switch (status) {
  'present' => 'حاضر',
  'late' => 'متأخر',
  'absent' => 'غائب',
  'excused' => 'غياب مبرر',
  _ => status,
};

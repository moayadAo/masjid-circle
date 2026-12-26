import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/quran/page_range.dart';

/// What was recited. Exactly one kind, with the fields of that kind.
sealed class RecitedPart {
  const RecitedPart();

  /// Null when [json] does not hold a complete part.
  static RecitedPart? fromJson(Map<String, dynamic> json) {
    final surahId = json['surah_id'] as int?;
    final fromPage = json['from_page'] as int?;
    final toPage = json['to_page'] as int?;
    final fromAyah = json['from_ayah'] as int?;
    final toAyah = json['to_ayah'] as int?;
    return switch (json['recitation_type']) {
      'pages' when fromPage != null && toPage != null => RecitedPages(
        PageRange(
          fromPage,
          toPage,
          fromHalf: PageHalf.parse(json['from_half']),
          toHalf: PageHalf.parse(json['to_half']),
        ),
      ),
      'surah' when surahId != null => RecitedSurah(surahId),
      'ayah_range' when surahId != null && fromAyah != null && toAyah != null =>
        RecitedAyahs(surahId, fromAyah, toAyah),
      _ => null,
    };
  }

  Map<String, dynamic> toJson();
}

class RecitedPages extends RecitedPart {
  const RecitedPages(this.range);
  final PageRange range;

  @override
  Map<String, dynamic> toJson() => {
    'recitation_type': 'pages',
    'from_page': range.from,
    'from_half': ?range.fromHalf?.wire,
    'to_page': range.to,
    'to_half': ?range.toHalf?.wire,
  };
}

class RecitedSurah extends RecitedPart {
  const RecitedSurah(this.surahId);
  final int surahId;

  @override
  Map<String, dynamic> toJson() => {
    'recitation_type': 'surah',
    'surah_id': surahId,
  };
}

class RecitedAyahs extends RecitedPart {
  const RecitedAyahs(this.surahId, this.from, this.to);
  final int surahId;
  final int from;
  final int to;

  @override
  Map<String, dynamic> toJson() => {
    'recitation_type': 'ayah_range',
    'surah_id': surahId,
    'from_ayah': from,
    'to_ayah': to,
  };
}

/// A recitation as the teacher entered it.
class RecitationInput {
  const RecitationInput({
    required this.cycleId,
    required this.circleId,
    required this.studentId,
    required this.part,
    required this.rating,
    required this.recitedAt,
    this.notes,
  });

  /// The other way round of [toJson].
  factory RecitationInput.fromJson(Map<String, dynamic> json) =>
      RecitationInput(
        cycleId: json['cycle_id'] as int,
        circleId: json['circle_id'] as int,
        studentId: json['student_id'] as int,
        part: RecitedPart.fromJson(json),
        rating: json['rating'] as String,
        recitedAt: json['recited_at'] as String,
        notes: json['notes'] as String?,
      );

  factory RecitationInput.of(RecitationModel r, {required int cycleId}) =>
      RecitationInput(
        cycleId: r.cycleId ?? cycleId,
        circleId: r.circleId,
        studentId: r.studentId,
        part: RecitedPart.fromJson({
          'recitation_type': r.recitationType,
          'from_page': r.pages?.from,
          'from_half': r.pages?.fromHalf?.wire,
          'to_page': r.pages?.to,
          'to_half': r.pages?.toHalf?.wire,
          'surah_id': r.surahId,
          'from_ayah': r.fromAyah,
          'to_ayah': r.toAyah,
        }),
        rating: r.rating,
        recitedAt: r.recitedAt,
        notes: r.notes,
      );

  final int cycleId;
  final int circleId;
  final int studentId;

  /// Null only when an old record does not say what was recited.
  final RecitedPart? part;
  final String rating;

  /// `yyyy-MM-dd` in the mosque's time. Never converted to UTC.
  final String recitedAt;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'cycle_id': cycleId,
    'circle_id': circleId,
    'student_id': studentId,
    ...?part?.toJson(),
    'rating': rating,
    'recited_at': recitedAt,
    'notes': ?notes,
  };

  /// For an edit: what no longer applies is null, or the server would keep it.
  Map<String, dynamic> toEditJson() => {
    'from_page': null,
    'from_half': null,
    'to_page': null,
    'to_half': null,
    'surah_id': null,
    'from_ayah': null,
    'to_ayah': null,
    'notes': null,
    ...toJson(),
  };
}

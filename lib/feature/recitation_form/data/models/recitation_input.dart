/// A recitation as the teacher entered it, before the server has it.
///
/// Only the fields of [recitationType] are set:
/// - `pages`: [fromPage], [toPage]
/// - `surah`: [surahId]
/// - `ayah_range`: [surahId], [fromAyah], [toAyah]
class RecitationInput {
  const RecitationInput({
    required this.cycleId,
    required this.circleId,
    required this.studentId,
    required this.recitationType,
    required this.rating,
    required this.recitedAt,
    this.fromPage,
    this.toPage,
    this.surahId,
    this.fromAyah,
    this.toAyah,
    this.notes,
  });

  /// The other way round of [toJson].
  factory RecitationInput.fromJson(Map<String, dynamic> json) =>
      RecitationInput(
        cycleId: json['cycle_id'] as int,
        circleId: json['circle_id'] as int,
        studentId: json['student_id'] as int,
        recitationType: json['recitation_type'] as String,
        rating: json['rating'] as String,
        recitedAt: json['recited_at'] as String,
        fromPage: json['from_page'] as int?,
        toPage: json['to_page'] as int?,
        surahId: json['surah_id'] as int?,
        fromAyah: json['from_ayah'] as int?,
        toAyah: json['to_ayah'] as int?,
        notes: json['notes'] as String?,
      );

  final int cycleId;
  final int circleId;
  final int studentId;
  final String recitationType;
  final String rating;

  /// `yyyy-MM-dd` in the mosque's time. Never converted to UTC.
  final String recitedAt;
  final int? fromPage;
  final int? toPage;
  final int? surahId;
  final int? fromAyah;
  final int? toAyah;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'cycle_id': cycleId,
    'circle_id': circleId,
    'student_id': studentId,
    'recitation_type': recitationType,
    if (fromPage != null) 'from_page': fromPage,
    if (toPage != null) 'to_page': toPage,
    if (surahId != null) 'surah_id': surahId,
    if (fromAyah != null) 'from_ayah': fromAyah,
    if (toAyah != null) 'to_ayah': toAyah,
    'rating': rating,
    'recited_at': recitedAt,
    if (notes != null) 'notes': notes,
  };
}

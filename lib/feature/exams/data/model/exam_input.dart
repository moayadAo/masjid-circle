import 'package:masjid/feature/exams/data/model/exam.dart';

/// An exam as it was entered, before the server has it.
class ExamInput {
  const ExamInput({
    required this.type,
    required this.cycleId,
    required this.circleId,
    required this.studentId,
    required this.toJuz,
    required this.passedAt,
    this.fromJuz,
    this.rating,
    this.score,
    this.maxScore,
    this.level,
    this.examinerName,
    this.certificateNo,
    this.notes,
  });

  /// From a queued save.
  factory ExamInput.fromJson(Map<String, dynamic> json) {
    final type = ExamType.parse(json['exam_type']);
    return ExamInput(
      type: type,
      cycleId: json['cycle_id'] as int,
      circleId: json['circle_id'] as int,
      studentId: json['student_id'] as int,
      fromJuz: json['from_juz'] as int?,
      toJuz: (json['to_juz'] ?? json['juz_number']) as int,
      passedAt: json['passed_at'] as String,
      rating: ExamRating.parse(json['rating']),
      score: json['score'] as num?,
      maxScore: json['max_score'] as num?,
      level: json['level'] as String?,
      examinerName: json['examiner_name'] as String?,
      certificateNo: json['certificate_no'] as String?,
      notes: json['notes'] as String?,
    );
  }

  final ExamType type;
  final int cycleId;
  final int circleId;
  final int studentId;

  /// Only for an Awqaf exam. A regular one is about [toJuz] alone.
  final int? fromJuz;
  final int toJuz;

  /// `yyyy-MM-dd` in the mosque's time.
  final String passedAt;

  /// Only for a regular exam: the server refuses it with a mark.
  final ExamRating? rating;
  final num? score;
  final num? maxScore;
  final String? level;
  final String? examinerName;
  final String? certificateNo;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'cycle_id': cycleId,
    'circle_id': circleId,
    'student_id': studentId,
    for (final field in toEditJson().entries)
      if (field.value != null) field.key: field.value,
  };

  /// Every field, so that an emptied one is emptied on the server too.
  Map<String, dynamic> toEditJson() => switch (type) {
    ExamType.juz => {
      'juz_number': toJuz,
      'rating': rating?.code,
      'passed_at': passedAt,
      'notes': notes,
    },
    ExamType.awqaf => {
      'exam_type': type.code,
      'from_juz': fromJuz,
      'to_juz': toJuz,
      'level': level,
      'score': score,
      'max_score': maxScore,
      'passed_at': passedAt,
      'examiner_name': examinerName,
      'certificate_no': certificateNo,
      'notes': notes,
    },
  };
}

import 'package:flutter/foundation.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

/// The inputs of the exam form, as typed.
@immutable
class ExamDraft {
  const ExamDraft({
    required this.type,
    required this.passedAt,
    this.fromJuz,
    this.toJuz,
    this.rating,
    this.score = '',
    this.maxScore = '100',
    this.level = '',
    this.examinerName = '',
    this.certificateNo = '',
    this.notes = '',
  });

  factory ExamDraft.of(ExamInput input, {required DateTime today}) => ExamDraft(
    type: input.type,
    passedAt: DateTime.tryParse(input.passedAt) ?? today,
    fromJuz: input.fromJuz,
    toJuz: input.toJuz,
    rating: input.rating,
    score: input.score == null ? '' : plainNumber(input.score!),
    maxScore: input.maxScore == null ? '100' : plainNumber(input.maxScore!),
    level: input.level ?? '',
    examinerName: input.examinerName ?? '',
    certificateNo: input.certificateNo ?? '',
    notes: input.notes ?? '',
  );

  final ExamType type;
  final DateTime passedAt;

  /// Only for an Awqaf exam. A regular one is about [toJuz] alone.
  final int? fromJuz;
  final int? toJuz;

  /// Chosen, for a regular exam. An Awqaf one is rated by its mark.
  final ExamRating? rating;
  final String score;
  final String maxScore;
  final String level;
  final String examinerName;
  final String certificateNo;
  final String notes;

  /// Inputs the form has. Errors about anything else go to the banner.
  Set<String> get fields => switch (type) {
    ExamType.juz => const {'juz_number', 'rating', 'passed_at', 'notes'},
    ExamType.awqaf => const {
      'from_juz',
      'to_juz',
      'level',
      'score',
      'max_score',
      'passed_at',
      'examiner_name',
      'certificate_no',
      'notes',
    },
  };

  /// The chosen rating, or what the mark is expected to earn.
  ExamRating? get expectedRating {
    if (type == ExamType.juz) return rating;
    final score = parseTypedNumber(this.score);
    final max = parseTypedNumber(maxScore);
    return score == null || max == null || max <= 0 || score > max
        ? null
        : ExamRating.ofScore(score, max);
  }

  bool get needsNotes => expectedRating == ExamRating.failed;

  /// What the server would refuse, by field, so the examiner knows before
  /// leaving the student, even without a connection.
  Map<String, String> errors({required DateTime today}) {
    final awqaf = type == ExamType.awqaf;
    final from = fromJuz;
    final to = toJuz;
    final mark = parseTypedNumber(score);
    final max = parseTypedNumber(maxScore);
    return {
      if (!awqaf && to == null) 'juz_number': 'اختر الجزء',
      if (!awqaf && rating == null) 'rating': 'اختر التقييم',
      if (awqaf) ...{
        if (from == null) 'from_juz': 'اختر الجزء الأول',
        if (to == null)
          'to_juz': 'اختر الجزء الأخير'
        else if (from != null && to < from)
          'to_juz': 'الجزء الأخير قبل الجزء الأول',
        if (mark == null || mark < 0)
          'score': 'اكتب الدرجة'
        else if (max != null && mark > max)
          'score': 'الدرجة أعلى من الدرجة العظمى',
        if (max == null || max < 1) 'max_score': 'اكتب الدرجة العظمى',
        if (examinerName.trim().isEmpty) 'examiner_name': 'اكتب اسم المختبِر',
      },
      if (passedAt.isAfter(today))
        'passed_at': 'لا يمكن اختيار يوم لم يأتِ بعد',
      if (needsNotes && notes.trim().isEmpty)
        'notes': 'اكتب ملاحظة عند عدم النجاح',
    };
  }

  /// Only when [errors] is empty.
  ExamInput toInput({
    required int cycleId,
    required int circleId,
    required int studentId,
  }) {
    final awqaf = type == ExamType.awqaf;
    String? text(String value) => value.trim().isEmpty ? null : value.trim();
    return ExamInput(
      type: type,
      cycleId: cycleId,
      circleId: circleId,
      studentId: studentId,
      fromJuz: awqaf ? fromJuz : null,
      toJuz: toJuz!,
      passedAt: isoDate(passedAt),
      rating: awqaf ? null : rating,
      score: awqaf ? parseTypedNumber(score) : null,
      maxScore: awqaf ? parseTypedNumber(maxScore) : null,
      level: text(level),
      examinerName: text(examinerName),
      certificateNo: text(certificateNo),
      notes: text(notes),
    );
  }

  ExamDraft copyWith({
    DateTime? passedAt,
    int? fromJuz,
    int? toJuz,
    ExamRating? rating,
    String? score,
    String? maxScore,
    String? level,
    String? examinerName,
    String? certificateNo,
    String? notes,
  }) => ExamDraft(
    type: type,
    passedAt: passedAt ?? this.passedAt,
    fromJuz: fromJuz ?? this.fromJuz,
    toJuz: toJuz ?? this.toJuz,
    rating: rating ?? this.rating,
    score: score ?? this.score,
    maxScore: maxScore ?? this.maxScore,
    level: level ?? this.level,
    examinerName: examinerName ?? this.examinerName,
    certificateNo: certificateNo ?? this.certificateNo,
    notes: notes ?? this.notes,
  );
}

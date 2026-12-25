import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';

/// What the exam form opens with.
class ExamFormArgs {
  const ExamFormArgs({
    required this.type,
    required this.studentId,
    required this.studentName,
    required this.circleId,
    this.circleName,
  }) : initial = null,
       replaces = null,
       edits = null;

  /// A new exam in place of [replaces], which the server refused.
  ExamFormArgs.correct(
    ExamInput this.initial, {
    required this.studentName,
    required String this.replaces,
    this.circleName,
  }) : type = initial.type,
       studentId = initial.studentId,
       circleId = initial.circleId,
       edits = null;

  /// A change to an exam the server has.
  ExamFormArgs.edit(Exam exam)
    : type = exam.type,
      studentId = exam.studentId ?? 0,
      studentName = exam.studentName ?? '',
      circleId = exam.circleId,
      circleName = exam.circleName,
      initial = ExamInput(
        type: exam.type,
        cycleId: exam.cycleId ?? 0,
        circleId: exam.circleId ?? 0,
        studentId: exam.studentId ?? 0,
        fromJuz: exam.fromJuz,
        toJuz: exam.toJuz ?? exam.juzNumber,
        passedAt: exam.date,
        rating: ExamRating.parse(exam.rating),
        score: exam.score,
        maxScore: exam.maxScore,
        level: exam.level,
        examinerName: exam.examinerName,
        certificateNo: exam.certificateNo,
        notes: exam.notes,
      ),
      replaces = null,
      edits = exam.id;

  final ExamType type;
  final int studentId;
  final String studentName;

  /// Null for a student in no circle, who cannot be examined.
  final int? circleId;
  final String? circleName;

  /// Values to start from.
  final ExamInput? initial;
  final String? replaces;
  final int? edits;
}

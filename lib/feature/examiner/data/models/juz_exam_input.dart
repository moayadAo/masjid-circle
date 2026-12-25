/// A juz exam as the examiner entered it, before the server has it.
class JuzExamInput {
  const JuzExamInput({
    required this.cycleId,
    required this.circleId,
    required this.studentId,
    required this.juzNumber,
    required this.rating,
    required this.passedAt,
    this.notes,
  });

  final int cycleId;
  final int circleId;
  final int studentId;
  final int juzNumber;
  final String rating;

  /// `yyyy-MM-dd` in the mosque's time.
  final String passedAt;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'cycle_id': cycleId,
    'circle_id': circleId,
    'student_id': studentId,
    'juz_number': juzNumber,
    'rating': rating,
    'passed_at': passedAt,
    if (notes != null) 'notes': notes,
  };
}

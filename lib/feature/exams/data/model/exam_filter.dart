import 'package:flutter/foundation.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';

enum ExamOrder {
  newest('الأحدث أولًا', {}),
  oldest('الأقدم أولًا', {'order_by': 'passed_at', 'order_direction': 'asc'}),
  juz('حسب الجزء', {'order_by': 'juz_number', 'order_direction': 'asc'});

  const ExamOrder(this.label, this.query);
  final String label;

  /// Empty is the server's own order.
  final Map<String, String> query;
}

/// Which exams of a list to show. Null means all.
@immutable
class ExamFilter {
  const ExamFilter({
    this.type,
    this.rating,
    this.juz,
    this.studentId,
    this.from,
    this.to,
    this.order = ExamOrder.newest,
  });

  final ExamType? type;
  final ExamRating? rating;
  final int? juz;
  final int? studentId;

  /// `yyyy-MM-dd`, both days included.
  final String? from;
  final String? to;
  final ExamOrder order;

  /// Whether the filter sheet hides something. The type has its own buttons.
  bool get isNarrowed =>
      rating != null ||
      juz != null ||
      studentId != null ||
      from != null ||
      to != null;

  /// An Awqaf exam covers a range, which cannot be searched by one juz.
  ExamFilter withType(ExamType? type) => ExamFilter(
    type: type,
    rating: rating,
    juz: type == ExamType.awqaf ? null : juz,
    studentId: studentId,
    from: from,
    to: to,
    order: order,
  );

  Map<String, dynamic> toQuery() => {
    'exam_type': ?type?.code,
    'rating': ?rating?.code,
    'juz_number': ?juz,
    'student_id': ?studentId,
    'date_from': ?from,
    'date_to': ?to,
    ...order.query,
  };
}

/// Whose exams a list is about, and which address knows them.
sealed class ExamScope {
  const ExamScope();
}

/// The students of one circle the user teaches.
class CircleExams extends ExamScope {
  const CircleExams(this.circleId);
  final int circleId;
}

/// One student of the user's circles.
class OwnStudentExams extends ExamScope {
  const OwnStudentExams(this.studentId);
  final int studentId;
}

/// Everyone in the mosque, this cycle. For the examiner.
class MosqueExams extends ExamScope {
  const MosqueExams();
}

/// Any student of the mosque, in every cycle. For the examiner.
class MosqueStudentExams extends ExamScope {
  const MosqueStudentExams(this.studentId);
  final int studentId;
}

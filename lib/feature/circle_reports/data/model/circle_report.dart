import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

typedef Json = Map<String, dynamic>;

Json _part(Json json, String key) => json[key] as Json? ?? const {};
List<Json> _rows(Json json, String key) =>
    (json[key] as List? ?? const []).cast<Json>();

/// How often a student, or a whole circle, came.
class AttendanceCounts {
  const AttendanceCounts({
    required this.present,
    required this.late,
    required this.absent,
    required this.excused,
    required this.rate,
  });

  factory AttendanceCounts.fromJson(Json json, {String rateKey = 'rate'}) =>
      AttendanceCounts(
        present: asInt(json['present']),
        late: asInt(json['late']),
        absent: asInt(json['absent']),
        excused: asInt(json['excused']),
        rate: json[rateKey] as num? ?? 0,
      );

  final int present;
  final int late;
  final int absent;
  final int excused;

  /// In percent, as the server counts it.
  final num rate;

  bool get isEmpty => present + late + absent + excused == 0;

  /// «50%», or a dash when attendance was never taken.
  String get rateLabel => isEmpty ? '—' : ltr('${plainNumber(rate)}%');
}

/// Exams taken, and how many of them were passed.
class ExamCounts {
  const ExamCounts({required this.count, required this.passed});

  factory ExamCounts.fromJson(Json json) =>
      ExamCounts(count: asInt(json['count']), passed: asInt(json['passed']));

  final int count;
  final int passed;
}

/// The first and last day the numbers are about.
typedef PeriodDays = ({String from, String to});

PeriodDays _days(Json json) => (
  from: _part(json, 'period')['from'] as String? ?? '',
  to: _part(json, 'period')['to'] as String? ?? '',
);

Map<String, num> _pagesByRating(Json json) => {
  for (final rating in const ['excellent', 'very_good', 'good', 'failed'])
    rating: _part(json, 'pages_by_rating')[rating] as num? ?? 0,
};

/// A circle in numbers over some days.
class CircleReport {
  const CircleReport({
    required this.circleName,
    required this.days,
    required this.enrolled,
    required this.sessions,
    required this.attendance,
    required this.pages,
    required this.pagesByRating,
    required this.recitations,
    required this.withoutRecitation,
    required this.juzExams,
    required this.awqafExams,
    required this.points,
    required this.students,
  });

  factory CircleReport.fromJson(Json json) {
    final kpis = _part(json, 'kpis');
    return CircleReport(
      circleName: _part(json, 'circle')['name'] as String? ?? '',
      days: _days(json),
      enrolled: asInt(kpis['enrolled_students']),
      sessions: asInt(kpis['sessions']),
      attendance: AttendanceCounts.fromJson(kpis, rateKey: 'attendance_rate'),
      pages: kpis['pages_recited'] as num? ?? 0,
      pagesByRating: _pagesByRating(kpis),
      recitations: asInt(kpis['recitations_count']),
      withoutRecitation: asInt(kpis['students_without_recitation']),
      juzExams: ExamCounts.fromJson(_part(kpis, 'juz_exams')),
      awqafExams: ExamCounts.fromJson(_part(kpis, 'awqaf_exams')),
      points: asInt(kpis['points_total']),
      students: _rows(json, 'students').map(StudentRow.fromJson).toList(),
    );
  }

  final String circleName;
  final PeriodDays days;
  final int enrolled;
  final int sessions;
  final AttendanceCounts attendance;

  /// Without the failed ones, and possibly with halves.
  final num pages;
  final Map<String, num> pagesByRating;
  final int recitations;

  /// Active students only.
  final int withoutRecitation;
  final ExamCounts juzExams;
  final ExamCounts awqafExams;
  final int points;
  final List<StudentRow> students;

  bool get isEmpty =>
      sessions == 0 &&
      recitations == 0 &&
      points == 0 &&
      juzExams.count + awqafExams.count == 0;
}

/// One student's line in the report of a circle.
class StudentRow {
  const StudentRow({
    required this.id,
    required this.name,
    required this.status,
    required this.attendance,
    required this.pages,
    required this.recitations,
    required this.examsPassed,
    required this.points,
    required this.rank,
  });

  factory StudentRow.fromJson(Json json) => StudentRow(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    status: json['enrollment_status'] as String? ?? 'active',
    attendance: AttendanceCounts.fromJson(json, rateKey: 'attendance_rate'),
    pages: json['pages'] as num? ?? 0,
    recitations: asInt(json['recitations_count']),
    examsPassed:
        asInt(json['juz_exams_passed']) + asInt(json['awqaf_exams_passed']),
    points: asInt(json['points']),
    rank: asInt(json['rank']),
  );

  final int id;
  final String name;

  /// `active`, `transferred`, `withdrawn` or `archived`. Someone who left keeps
  /// what they did before.
  final String status;
  final AttendanceCounts attendance;
  final num pages;
  final int recitations;
  final int examsPassed;
  final int points;
  final int rank;

  bool get isActive => status == 'active';
  bool get didNotRecite => isActive && recitations == 0;
}

enum StudentOrder {
  points('النقاط'),
  attendance('الحضور'),
  pages('الصفحات');

  const StudentOrder(this.label);
  final String label;

  /// Highest first. Equals stay as the server lists them.
  List<StudentRow> sort(List<StudentRow> students) {
    num value(StudentRow student) => switch (this) {
      points => student.points,
      // Attendance that was never taken comes after the lowest.
      attendance => student.attendance.isEmpty ? -1 : student.attendance.rate,
      pages => student.pages,
    };
    return [
      for (final (_, student)
          in students.indexed.toList()..sort((a, b) {
            final byValue = value(b.$2).compareTo(value(a.$2));
            return byValue != 0 ? byValue : a.$1.compareTo(b.$1);
          }))
        student,
    ];
  }
}

/// One student over some days, in one circle.
class StudentReport {
  const StudentReport({
    required this.name,
    required this.publicCode,
    required this.status,
    required this.circleName,
    required this.days,
    required this.attendance,
    required this.lastSessions,
    required this.pages,
    required this.pagesByRating,
    required this.recitations,
    required this.lastRecitations,
    required this.exams,
    required this.points,
    required this.pointsBySource,
  });

  factory StudentReport.fromJson(Json json) {
    final student = _part(json, 'student');
    final attendance = _part(json, 'attendance');
    final recitations = _part(json, 'recitations');
    final points = _part(json, 'points');
    return StudentReport(
      name: student['name'] as String? ?? '',
      publicCode: student['public_code'] as String? ?? '',
      status: student['enrollment_status'] as String? ?? 'active',
      circleName: _part(json, 'circle')['name'] as String? ?? '',
      days: _days(json),
      attendance: AttendanceCounts.fromJson(attendance),
      lastSessions: _rows(
        attendance,
        'recent',
      ).map((row) => ReportEvent.fromJson(row, 'status')).toList(),
      pages: recitations['pages'] as num? ?? 0,
      pagesByRating: _pagesByRating(recitations),
      recitations: asInt(recitations['count']),
      lastRecitations: _rows(
        recitations,
        'recent',
      ).map((row) => ReportEvent.fromJson(row, 'rating')).toList(),
      exams: _rows(
        _part(json, 'exams'),
        'items',
      ).map((row) => ReportEvent.fromJson(row, 'rating')).toList(),
      points: asInt(points['total']),
      pointsBySource: {
        for (final MapEntry(:key, :value) in _part(points, 'by_source').entries)
          key: asInt(value),
      },
    );
  }

  final String name;
  final String publicCode;
  final String status;
  final String circleName;
  final PeriodDays days;
  final AttendanceCounts attendance;
  final List<ReportEvent> lastSessions;
  final num pages;
  final Map<String, num> pagesByRating;
  final int recitations;
  final List<ReportEvent> lastRecitations;
  final List<ReportEvent> exams;
  final int points;

  /// By the server's names, zeros included.
  final Map<String, int> pointsBySource;
}

/// A day the student came, recited or was examined.
class ReportEvent {
  const ReportEvent({
    required this.date,
    required this.result,
    required this.points,
    this.what,
    this.type,
    this.score,
    this.maxScore,
  });

  factory ReportEvent.fromJson(Json json, String resultKey) => ReportEvent(
    date: json['date'] as String? ?? '',
    result: json[resultKey] as String? ?? '',
    points: asInt(json['points']),
    what: json['range_label'] as String?,
    type: (json['recitation_type'] ?? json['exam_type']) as String?,
    score: json['score'] as num?,
    maxScore: json['max_score'] as num?,
  );

  final String date;

  /// A rating, or an attendance status.
  final String result;
  final int points;

  /// What was recited, in the server's words.
  final String? what;
  final String? type;
  final num? score;
  final num? maxScore;
}

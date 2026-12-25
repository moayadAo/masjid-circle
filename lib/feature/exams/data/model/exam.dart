import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/shared/models/record_labels.dart';

enum ExamType {
  /// One juz, rated by the examiner.
  juz('juz', 'اختبار جزء'),

  /// Taken at the Awqaf ministry over a range of juz, with a mark.
  awqaf('awqaf', 'اختبار أوقاف');

  const ExamType(this.code, this.label);
  final String code;
  final String label;

  static ExamType parse(Object? code) => code == awqaf.code ? awqaf : juz;
}

enum ExamRating {
  excellent('excellent'),
  veryGood('very_good'),
  good('good'),
  failed('failed');

  const ExamRating(this.code);
  final String code;

  String get label => ratingLabel(code);

  static ExamRating? parse(Object? code) =>
      values.where((rating) => rating.code == code).firstOrNull;

  /// What the server makes of an Awqaf mark (`config/exams.php` there). Only a
  /// preview: the rating that is kept is the one in the server's answer.
  static ExamRating ofScore(num score, num maxScore) {
    final percent = maxScore > 0 ? score / maxScore * 100 : 0;
    if (percent >= 90) return excellent;
    if (percent >= 80) return veryGood;
    return percent >= 70 ? good : failed;
  }
}

/// A recorded exam.
class Exam {
  const Exam({
    required this.id,
    required this.type,
    required this.juzNumber,
    required this.rating,
    required this.points,
    required this.date,
    required this.rangeLabel,
    this.fromJuz,
    this.toJuz,
    this.score,
    this.maxScore,
    this.level,
    this.examinerName,
    this.certificateNo,
    this.notes,
    this.studentId,
    this.studentName,
    this.recordedBy,
    this.circleId,
    this.circleName,
    this.cycleId,
  });

  /// Servers before the Awqaf exams send only the first few fields.
  factory Exam.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> part(String key) =>
        json[key] as Map<String, dynamic>? ?? const {};
    final juz = asInt(json['juz_number']);
    return Exam(
      id: json['id'] as int,
      type: ExamType.parse(json['exam_type']),
      juzNumber: juz,
      fromJuz: asIntOrNull(json['from_juz']),
      toJuz: asIntOrNull(json['to_juz']),
      rating: json['rating'] as String? ?? '',
      points: asInt(json['points_awarded']),
      date: json['passed_at'] as String? ?? '',
      rangeLabel: json['range_label'] as String? ?? 'الجزء $juz',
      score: json['score'] as num?,
      maxScore: json['max_score'] as num?,
      level: json['level'] as String?,
      examinerName: json['examiner_name'] as String?,
      certificateNo: json['certificate_no'] as String?,
      notes: json['notes'] as String?,
      studentId: part('student')['id'] as int?,
      studentName: part('student')['full_name'] as String?,
      recordedBy: part('teacher')['name'] as String?,
      circleId: part('circle')['id'] as int?,
      circleName: part('circle')['name'] as String?,
      cycleId: part('cycle')['id'] as int?,
    );
  }

  final int id;
  final ExamType type;

  /// The last juz of the range, for an Awqaf exam.
  final int juzNumber;
  final int? fromJuz;
  final int? toJuz;
  final String rating;
  final int points;

  /// `yyyy-MM-dd`
  final String date;

  /// «الجزء 30» or «الأجزاء 28–30»
  final String rangeLabel;
  final num? score;
  final num? maxScore;
  final String? level;

  /// Who examined at the Awqaf. [recordedBy] is who entered it here.
  final String? examinerName;
  final String? certificateNo;
  final String? notes;
  final int? studentId;
  final String? studentName;
  final String? recordedBy;
  final int? circleId;
  final String? circleName;
  final int? cycleId;

  bool get isAwqaf => type == ExamType.awqaf;
}

/// `92 / 100`, for use inside Arabic text, or null for an exam without a mark.
String? scoreLabel(num? score, num? maxScore) => score == null
    ? null
    : ltr('${plainNumber(score)} / ${plainNumber(maxScore ?? 100)}');

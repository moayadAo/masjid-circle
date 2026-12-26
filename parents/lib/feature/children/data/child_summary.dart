import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/ui/attendance_style.dart';

/// What a child did in a period, as the mosque's own report counts it.
@immutable
class ChildSummary {
  const ChildSummary({
    required this.points,
    required this.pointsBySource,
    required this.rank,
    required this.attendance,
    required this.attendanceRate,
    required this.recitations,
    required this.pages,
    required this.examsPassed,
    required this.examsFailed,
    required this.lastRecitation,
  });

  factory ChildSummary.fromJson(Map<String, dynamic> json) {
    final points = json['points'] as Map? ?? const {};
    final attendance = json['attendance'] as Map? ?? const {};
    final recitations = json['recitations'] as Map? ?? const {};
    final exams = json['juz_exams'] as Map? ?? const {};
    // PHP writes an empty map as an empty list.
    final sources = points['by_source'];
    final last = json['latest_recitation_date'] as String?;
    return ChildSummary(
      points: asInt(points['total']),
      pointsBySource: {
        if (sources is Map)
          for (final MapEntry(:key, :value) in sources.entries)
            if (asInt(value) != 0) '$key': asInt(value),
      },
      rank: asIntOrNull(points['rank_in_circle']),
      attendance: {
        for (final status in AttendanceStyle.values)
          status: asInt(attendance[status.name]),
      },
      attendanceRate: attendance['rate'] as num? ?? 0,
      recitations: asInt(recitations['total_recitations']),
      pages: recitations['total_pages'] as num? ?? 0,
      examsPassed: asInt(exams['passed']),
      examsFailed: asInt(exams['failed']),
      lastRecitation: last == null || last.length < 10
          ? null
          : last.substring(0, 10),
    );
  }

  final int points;

  /// Only the sources that gave or took any.
  final Map<String, int> pointsBySource;
  final int? rank;
  final Map<AttendanceStyle, int> attendance;
  final num attendanceRate;
  final int recitations;
  final num pages;
  final int examsPassed;
  final int examsFailed;

  /// `yyyy-MM-dd`
  final String? lastRecitation;

  bool get hasAttendance => attendance.values.any((count) => count > 0);
}

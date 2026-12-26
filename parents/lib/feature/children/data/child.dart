import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/json_num.dart';

/// A child linked to the account, with the figures of today.
@immutable
class Child {
  const Child({
    required this.id,
    required this.name,
    required this.status,
    required this.points,
    required this.attendanceRate,
    this.circle,
    this.teacher,
  });

  factory Child.fromJson(Map<String, dynamic> json) {
    final circle = json['circle'] as Map?;
    return Child(
      id: asInt(json['id']),
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      points: asInt(json['points_total']),
      attendanceRate: json['attendance_rate_30d'] as num? ?? 0,
      circle: circle?['name'] as String?,
      teacher: circle?['teacher_name'] as String?,
    );
  }

  static List<Child> listFrom(Object? rows) => [
    for (final row in rows as List? ?? const [])
      Child.fromJson(row as Map<String, dynamic>),
  ];

  final int id;
  final String name;
  final String status;
  final int points;

  /// Percent of the last 30 days. Also 0 when there was no lesson.
  final num attendanceRate;

  /// Null when the child is in no circle of the running cycle.
  final String? circle;
  final String? teacher;
}

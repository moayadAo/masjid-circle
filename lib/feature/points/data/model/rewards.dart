import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';

/// What a teacher may still give away in one circle this period.
@immutable
class RewardBudget {
  const RewardBudget({
    required this.canGrant,
    this.total = 0,
    this.spent = 0,
    this.remaining = 0,
    this.maxPerGrant = 0,
    this.periodLabel = '',
    this.periodEnd = '',
    this.reasons = const [],
    this.leftByStudent = const {},
  });

  factory RewardBudget.fromJson(Map<String, dynamic> json) {
    final period = json['period'];
    final students = json['students'];
    return RewardBudget(
      // Only `GET /reward-budget` says it; the answer to a grant does not.
      canGrant: json['can_grant'] as bool? ?? json['enabled'] == true,
      total: asInt(json['total']),
      spent: asInt(json['spent']),
      remaining: asInt(json['remaining']),
      maxPerGrant: asInt(json['max_per_grant']),
      periodLabel: period is Map ? period['label'] as String? ?? '' : '',
      periodEnd: period is Map ? period['end'] as String? ?? '' : '',
      reasons: PointsReason.listOf(json['reasons']),
      leftByStudent: {
        if (students is List)
          for (final s in students.cast<Map<String, dynamic>>())
            s['student_id'] as int: asInt(s['cap_left']),
      },
    );
  }

  /// The server takes no more students than this in one request.
  static const maxStudents = 50;

  final bool canGrant;
  final int total;
  final int spent;
  final int remaining;
  final int maxPerGrant;
  final String periodLabel;
  final String periodEnd;
  final List<PointsReason> reasons;

  /// Student id to the points they may still get this period.
  final Map<int, int> leftByStudent;

  /// The most each of [studentIds] can get when all get the same.
  int maxFor(Iterable<int> studentIds) {
    if (studentIds.isEmpty) return 0;
    final left = studentIds.map((id) => leftByStudent[id] ?? 0).reduce(min);
    return max(
      0,
      [left, maxPerGrant, remaining ~/ studentIds.length].reduce(min),
    );
  }
}

/// A reward this teacher gave.
@immutable
class RewardGrant {
  const RewardGrant({
    required this.id,
    required this.studentName,
    required this.points,
    required this.reason,
    required this.createdAt,
    this.note,
    this.reversed = false,
    this.reversalReason,
  });

  factory RewardGrant.fromJson(Map<String, dynamic> json) => RewardGrant(
    id: json['id'] as int,
    studentName: (json['student'] as Map?)?['full_name'] as String? ?? '—',
    points: asInt(json['points']),
    reason: json['reason_label'] as String? ?? '',
    createdAt: json['created_at'] as String? ?? '',
    note: json['note'] as String?,
    reversed: json['reversed'] == true,
    reversalReason: json['reversal_reason'] as String?,
  );

  final int id;
  final String studentName;
  final int points;
  final String reason;
  final String createdAt;
  final String? note;

  /// Taken back by the management.
  final bool reversed;
  final String? reversalReason;

  /// The mosque's day: the server writes the time in the mosque's zone.
  String get day => createdAt.split('T').first;
}

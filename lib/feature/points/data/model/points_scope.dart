import 'package:flutter/foundation.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/format/json_num.dart';

/// What a balance adds up: one cycle, or the year its cycle belongs to.
@immutable
class PointsScope {
  const PointsScope.cycle() : isYear = false, yearName = null;
  const PointsScope.year(this.yearName) : isYear = true;

  factory PointsScope.fromJson(Map<String, dynamic> json) =>
      json['scope'] == 'year'
      ? PointsScope.year((json['points_year'] as Map?)?['name'] as String?)
      : const PointsScope.cycle();

  /// The balance the server shows by default in the running cycle.
  factory PointsScope.current(AccessContext access) =>
      access.pointsYearId == null
      ? const PointsScope.cycle()
      : PointsScope.year(access.pointsYearName);

  final bool isYear;
  final String? yearName;

  String get label => !isYear
      ? 'رصيد الدورة'
      : yearName == null
      ? 'رصيد السنة'
      : 'رصيد سنة $yearName';
}

/// A student's balance, as shown on their profile.
@immutable
class StudentPoints {
  const StudentPoints({
    required this.total,
    required this.scope,
    required this.cycleTotal,
    this.rankInCircle,
  });

  factory StudentPoints.fromJson(Map<String, dynamic> json) => StudentPoints(
    total: asInt(json['total']),
    scope: PointsScope.fromJson(json),
    cycleTotal: asInt(json['cycle_total'], fallback: asInt(json['total'])),
    rankInCircle: asIntOrNull(json['rank_in_circle']),
  );

  final int total;
  final PointsScope scope;

  /// The part of a year's balance that belongs to the running cycle.
  final int cycleTotal;
  final int? rankInCircle;
}

import 'package:flutter/foundation.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/feature/points/data/model/points_scope.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// Where points come from, named for the filter. Rows show the server's label,
/// so a type added later still reads well.
enum PointType {
  attendance('attendance', 'حضور'),
  recitation('recitation', 'تسميع'),
  juzExam('juz_exam', 'اختبار'),
  reward('teacher_reward', 'مكافأة'),
  deduction('teacher_deduction', 'خصم'),
  monthlyBonus('monthly_attendance_bonus', 'مكافأة شهرية'),
  manual('manual_adjustment', 'تعديل يدوي');

  const PointType(this.code, this.label);
  final String code;
  final String label;
}

/// One movement in a student's points.
@immutable
class PointEntry {
  const PointEntry({
    required this.id,
    required this.date,
    required this.typeLabel,
    required this.points,
    required this.actorName,
    this.description,
    this.reason,
    this.notes,
    this.canUndo = false,
  });

  factory PointEntry.fromJson(Map<String, dynamic> json) => PointEntry(
    id: json['id'] as int,
    date: json['date'] as String? ?? '',
    typeLabel: json['source_type_label'] as String? ?? 'نقاط',
    points: asInt(json['points']),
    actorName: (json['actor'] as Map?)?['name'] as String?,
    description: json['description'] as String?,
    reason: json['reason_label'] as String?,
    notes: json['notes'] as String?,
    canUndo: json['can_undo'] == true,
  );

  final int id;

  /// `yyyy-MM-dd`: the day of the lesson, not of the entry.
  final String date;
  final String typeLabel;
  final int points;
  final String? actorName;
  final String? description;
  final String? reason;
  final String? notes;

  /// The user's own deduction, still within the minutes allowed.
  final bool canUndo;
}

/// What the ledger adds up to, over the same filter as its rows.
@immutable
class LedgerSummary {
  const LedgerSummary({
    required this.scope,
    required this.total,
    required this.carriedIn,
    required this.byType,
  });

  factory LedgerSummary.fromJson(Map<String, dynamic> json) {
    final byType = json['by_type'];
    return LedgerSummary(
      scope: PointsScope.fromJson(json),
      total: asInt(json['total']),
      carriedIn: asInt(json['carried_in']),
      byType: byType is Map
          ? {for (final e in byType.entries) '${e.key}': asInt(e.value)}
          : const {},
    );
  }

  final PointsScope scope;
  final int total;

  /// Points brought over from last year. They have no row of their own.
  final int carriedIn;
  final Map<String, int> byType;
}

@immutable
class LedgerPage {
  const LedgerPage({required this.entries, required this.summary});

  final PaginatedResult<PointEntry> entries;
  final LedgerSummary summary;
}

@immutable
class LedgerFilter {
  const LedgerFilter({
    this.onlyCycle = false,
    this.from,
    this.to,
    this.types = const {},
  });

  /// The running cycle alone, in place of its whole year.
  final bool onlyCycle;
  final String? from;
  final String? to;
  final Set<PointType> types;

  bool get hasDates => from != null || to != null;
  bool get isEmpty => !onlyCycle && !hasDates && types.isEmpty;

  LedgerFilter withDates(String? from, String? to) =>
      LedgerFilter(onlyCycle: onlyCycle, from: from, to: to, types: types);

  LedgerFilter withScope({required bool onlyCycle}) =>
      LedgerFilter(onlyCycle: onlyCycle, from: from, to: to, types: types);

  LedgerFilter toggled(PointType type) => LedgerFilter(
    onlyCycle: onlyCycle,
    from: from,
    to: to,
    types: types.contains(type)
        ? types.difference({type})
        : types.union({type}),
  );

  Map<String, dynamic> toQuery({required int? cycleId}) => {
    if (onlyCycle) 'cycle_id': ?cycleId,
    'from': ?from,
    'to': ?to,
    if (types.isNotEmpty) 'source_types[]': [for (final t in types) t.code],
  };
}

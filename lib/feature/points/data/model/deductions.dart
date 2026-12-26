import 'package:flutter/foundation.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid_core/format/json_num.dart';

/// What a teacher may deduct from one student right now.
@immutable
class DeductionPreview {
  const DeductionPreview({
    required this.enabled,
    required this.balance,
    required this.maxAllowed,
    required this.reasons,
    required this.undoWindow,
  });

  factory DeductionPreview.fromJson(Map<String, dynamic> json) =>
      DeductionPreview(
        enabled: json['enabled'] == true,
        balance: asInt(json['balance_before']),
        maxAllowed: asInt(json['max_allowed_now']),
        reasons: PointsReason.listOf(json['reasons']),
        undoWindow: Duration(minutes: asInt(json['undo_minutes'])),
      );

  final bool enabled;
  final int balance;
  final int maxAllowed;
  final List<PointsReason> reasons;

  /// How long the teacher may take a deduction back.
  final Duration undoWindow;
}

/// A deduction the server stored.
@immutable
class Deduction {
  const Deduction({
    required this.id,
    required this.points,
    required this.balance,
    required this.canUndo,
  });

  factory Deduction.fromJson(Map<String, dynamic> json) {
    final transaction = json['transaction'] as Map<String, dynamic>;
    return Deduction(
      id: transaction['id'] as int,
      points: asInt(transaction['points']).abs(),
      balance: asInt((json['balance'] as Map)['total']),
      canUndo: transaction['can_undo'] == true,
    );
  }

  final int id;
  final int points;

  /// The student's balance after it, from the server.
  final int balance;
  final bool canUndo;
}

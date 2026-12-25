import 'package:flutter/foundation.dart';

/// Why points were given or taken. The list comes from the server.
@immutable
class PointsReason {
  const PointsReason({required this.code, required this.label});

  static const _other = 'other';

  final String code;
  final String label;

  bool get needsNote => code == _other;

  static List<PointsReason> listOf(Object? json) => [
    if (json is List)
      for (final reason in json.cast<Map<String, dynamic>>())
        PointsReason(
          code: reason['code'] as String,
          label: reason['label'] as String,
        ),
  ];
}

/// What the teacher filled in, the same for a reward and a deduction.
@immutable
class PointsInput {
  const PointsInput({
    required this.points,
    required this.reason,
    required this.note,
  });

  final int points;
  final PointsReason reason;
  final String? note;

  Map<String, dynamic> toJson() => {
    'points': points,
    'reason_code': reason.code,
    'note': ?note,
  };
}

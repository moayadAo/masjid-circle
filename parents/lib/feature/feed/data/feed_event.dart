import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

enum FeedKind { absence, late, exam, points, other }

/// Something that happened to a child.
@immutable
class FeedEvent {
  const FeedEvent({
    required this.id,
    required this.kind,
    required this.childId,
    required this.childName,
    required this.text,
    required this.day,
    required this.isRead,
  });

  factory FeedEvent.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'];
    final details = payload is Map ? payload : const <Object?, Object?>{};
    final kind = switch (json['type']) {
      'absence' => FeedKind.absence,
      'late' => FeedKind.late,
      'exam_result' => FeedKind.exam,
      'points_manual' => FeedKind.points,
      _ => FeedKind.other,
    };
    final child = json['student'] as Map? ?? const {};
    final time = DateTime.tryParse(json['occurred_at'] as String? ?? '');
    return FeedEvent(
      id: asInt(json['id']),
      kind: kind,
      childId: asInt(child['id']),
      childName: child['name'] as String? ?? '',
      text: _text(kind, json['type_label'] as String? ?? '', details),
      // The day of the lesson or exam. Points have only a moment.
      day:
          details['date'] as String? ??
          (time == null ? null : isoDate(time.toLocal())),
      isRead: json['read_at'] != null,
    );
  }

  final int id;
  final FeedKind kind;
  final int childId;
  final String childName;
  final String text;

  /// `yyyy-MM-dd`
  final String? day;
  final bool isRead;

  FeedEvent get asRead => FeedEvent(
    id: id,
    kind: kind,
    childId: childId,
    childName: childName,
    text: text,
    day: day,
    isRead: true,
  );

  static String _text(
    FeedKind kind,
    String label,
    Map<Object?, Object?> details,
  ) {
    switch (kind) {
      case FeedKind.absence || FeedKind.late:
        return [
          details['status_label'] ?? label,
          if (details['circle'] case final String circle) 'في $circle',
        ].join(' ');
      case FeedKind.exam:
        final score = details['score'];
        final outOf = details['max_score'];
        return [
          'اختبار ${details['range_label'] ?? ''}'.trim(),
          ?details['rating_label'],
          if (score is num)
            ltr(
              outOf is num
                  ? '${plainNumber(score)} / ${plainNumber(outOf)}'
                  : plainNumber(score),
            ),
          if (details['passed'] case final bool passed)
            passed ? 'ناجح' : 'لم ينجح',
        ].join('، ');
      case FeedKind.points:
        final points = asInt(details['points']);
        return [
          points < 0
              ? 'خصم ${pointsCount(-points)}'
              : 'إضافة ${pointsCount(points)}',
          ?details['reason_label'] ?? details['source_label'],
        ].join('، ');
      case FeedKind.other:
        return label;
    }
  }
}

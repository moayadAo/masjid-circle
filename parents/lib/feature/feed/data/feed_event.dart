import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

/// What happened. One added later still shows its text.
enum FeedKind {
  absence('absence'),
  late('late'),
  attendanceCorrected('attendance_corrected'),
  recitation('recitation'),
  exam('exam_result'),
  points('points_manual'),
  announcement('announcement'),
  other('');

  const FeedKind(this.code);
  final String code;

  static FeedKind parse(Object? code) =>
      values.firstWhere((k) => k.code == code, orElse: () => other);
}

/// Something that happened to a child, or a message from the mosque.
@immutable
class FeedEvent {
  const FeedEvent({
    required this.id,
    required this.kind,
    required this.childId,
    required this.title,
    required this.text,
    required this.day,
    required this.isRead,
  });

  factory FeedEvent.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'];
    final details = payload is Map ? payload : const <Object?, Object?>{};
    final kind = FeedKind.parse(json['type']);
    final label = json['type_label'] as String? ?? '';
    final child = json['student'] as Map? ?? const {};
    final time = DateTime.tryParse(json['occurred_at'] as String? ?? '');
    return FeedEvent(
      id: asInt(json['id']),
      kind: kind,
      childId: child['id'] as int?,
      title: kind == FeedKind.announcement
          ? details['title'] as String? ?? label
          : child['name'] as String? ?? label,
      text: _text(kind, label, details),
      // The day of the lesson or exam. Points have only a moment.
      day:
          details['date'] as String? ??
          (time == null ? null : isoDate(time.toLocal())),
      isRead: json['read_at'] != null,
    );
  }

  final int id;
  final FeedKind kind;

  /// Null for a message to all parents.
  final int? childId;

  /// The child, or what a message is about.
  final String title;
  final String text;

  /// `yyyy-MM-dd`
  final String? day;
  final bool isRead;

  FeedEvent get asRead => FeedEvent(
    id: id,
    kind: kind,
    childId: childId,
    title: title,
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
      case FeedKind.attendanceCorrected:
        return [
          'صُحّح الحضور:',
          details['status_label'] ?? label,
          if (details['circle'] case final String circle) 'في $circle',
        ].join(' ');
      case FeedKind.recitation:
        final pages = details['recitation_type'] == 'pages';
        return [
          'سمّع ${pages ? 'صفحات ' : ''}${details['range_label'] ?? ''}'.trim(),
          ?details['rating_label'],
        ].join('، ');
      case FeedKind.announcement:
        return details['body'] as String? ?? '';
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

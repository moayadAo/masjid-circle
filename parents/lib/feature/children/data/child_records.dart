import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

String? _circle(Map<String, dynamic> json) =>
    (json['circle'] as Map?)?['name'] as String?;

/// One lesson, and whether the child was there.
@immutable
class Attendance {
  const Attendance({
    required this.date,
    required this.status,
    required this.label,
    this.circle,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) => Attendance(
    date: json['date'] as String? ?? '',
    status: json['status'] as String? ?? '',
    label: json['status_label'] as String? ?? '',
    circle: _circle(json),
  );

  final String date;
  final String status;
  final String label;
  final String? circle;
}

/// One recitation.
@immutable
class Recitation {
  const Recitation({
    required this.date,
    required this.range,
    required this.pages,
    required this.rating,
    required this.points,
    this.isPages = false,
    this.circle,
  });

  factory Recitation.fromJson(Map<String, dynamic> json) {
    final range = json['range_label'] as String? ?? '';
    final pages = json['pages_count'] as num? ?? 0;
    final isPages = json['recitation_type'] == 'pages';
    return Recitation(
      date: json['recited_at'] as String? ?? '',
      range: isPages ? '${pages == 1 ? 'صفحة' : 'صفحات'} $range' : range,
      pages: pages,
      rating: json['rating'] as String? ?? '',
      points: asInt(json['points_awarded']),
      isPages: isPages,
      circle: _circle(json),
    );
  }

  final String date;
  final String range;

  /// Otherwise a surah or verses were recited.
  final bool isPages;
  final num pages;
  final String rating;
  final int points;
  final String? circle;
}

/// Everything recited on one day.
@immutable
class RecitationDay {
  const RecitationDay({required this.date, required this.items, this.pages});

  final String date;
  final List<Recitation> items;

  /// Null while the rest of the day may still be on the server's next page.
  final num? pages;

  /// Days of [items], which come newest first.
  static List<RecitationDay> of(
    List<Recitation> items, {
    required bool hasMore,
  }) {
    final byDay = <String, List<Recitation>>{};
    for (final item in items) {
      (byDay[item.date] ??= []).add(item);
    }
    final last = items.lastOrNull?.date;
    return [
      for (final MapEntry(key: date, value: items) in byDay.entries)
        RecitationDay(
          date: date,
          items: items,
          pages: hasMore && date == last
              ? null
              : items.fold<num>(0, (sum, item) => sum + item.pages),
        ),
    ];
  }
}

/// An exam in one or more parts of the Quran.
@immutable
class Exam {
  const Exam({
    required this.isAwqaf,
    required this.range,
    required this.date,
    required this.points,
    this.rating,
    this.score,
    this.passed,
  });

  factory Exam.fromJson(Map<String, dynamic> json) {
    final score = json['score'] as num?;
    final outOf = json['max_score'] as num?;
    return Exam(
      isAwqaf: json['exam_type'] == 'awqaf',
      range: json['range_label'] as String? ?? '',
      date: json['passed_at'] as String? ?? '',
      points: asInt(json['points_awarded']),
      rating: json['rating'] as String?,
      score: score == null
          ? null
          : ltr(
              outOf == null
                  ? plainNumber(score)
                  : '${plainNumber(score)} / ${plainNumber(outOf)}',
            ),
      passed: json['passed'] as bool?,
    );
  }

  final bool isAwqaf;
  final String range;
  final String date;
  final int points;
  final String? rating;

  /// `92 / 100`
  final String? score;

  /// Null where the rating says it.
  final bool? passed;
}

/// One change of the points.
@immutable
class PointEntry {
  const PointEntry({
    required this.date,
    required this.source,
    required this.points,
    this.description,
    this.reason,
  });

  factory PointEntry.fromJson(Map<String, dynamic> json) {
    final date = json['date'] as String? ?? '';
    final description = json['description'] as String?;
    return PointEntry(
      date: date,
      source: json['source_label'] as String? ?? '',
      points: asInt(json['points']),
      // For a lesson the server repeats the day, which has a line of its own.
      description: date.isEmpty
          ? description
          : description?.replaceFirst(' — $date', ''),
      reason: json['reason_label'] as String?,
    );
  }

  final String date;
  final String source;
  final int points;
  final String? description;
  final String? reason;
}

/// The balance above the list of changes, as the server counts it.
@immutable
class PointsBalance {
  const PointsBalance({required this.total, required this.carriedIn});

  factory PointsBalance.fromJson(Map<String, dynamic> json) => PointsBalance(
    total: asInt(json['total']),
    carriedIn: asInt(json['carried_in']),
  );

  final int total;

  /// Brought along from another circle or cycle, and in no line of the list.
  final int carriedIn;
}

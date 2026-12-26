import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid_core/error/failure.dart';

@immutable
class CircleSummary {
  const CircleSummary({
    required this.id,
    required this.name,
    required this.studentsCount,
    required this.lessons,
    this.isHelper = false,
  });

  final int id;
  final String name;
  final int studentsCount;
  final List<Lesson> lessons;

  /// The user only records recitations here.
  final bool isHelper;

  Lesson? lessonOn(DateTime date) =>
      lessons.where((lesson) => lesson.isOn(date)).firstOrNull;
}

/// A weekly lesson time.
@immutable
class Lesson {
  const Lesson({required this.day, required this.start});

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
    day: json['day_of_week'] as String? ?? '',
    start: json['start_time'] as String? ?? '',
  );

  static const _days = {
    'saturday': 'السبت',
    'sunday': 'الأحد',
    'monday': 'الاثنين',
    'tuesday': 'الثلاثاء',
    'wednesday': 'الأربعاء',
    'thursday': 'الخميس',
    'friday': 'الجمعة',
  };

  /// In English and lower case, as the server names it.
  final String day;

  /// `HH:mm`, sometimes with seconds.
  final String start;

  String get time => start.length >= 5 ? start.substring(0, 5) : start;
  String get label => '${_days[day] ?? day} $time'.trim();

  /// In the order of [DateTime.weekday], which starts on Monday.
  static const _weekdays = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  bool isOn(DateTime date) => day == _weekdays[date.weekday - 1];
}

/// The user's circles and their students. They live on the phone, so both
/// lists open at once and without a connection.
class CirclesRepository {
  CirclesRepository({required this.engine});

  final SyncEngine engine;

  AppDatabase? get _db => engine.store.db;

  Future<Failure?> refresh() => engine.refresh();

  /// Own circles first, then those the user helps in. Null until the first
  /// copy has arrived.
  Stream<List<CircleSummary>?> watchCircles() {
    final db = _db;
    if (db == null) return const Stream.empty();
    final count = db.students.id.count();
    final query =
        db.select(db.circles).join([
            leftOuterJoin(
              db.students,
              db.students.circleId.equalsExp(db.circles.id),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..groupBy([db.circles.id])
          ..orderBy([OrderingTerm.asc(db.circles.position)]);
    return query.watch().asyncMap(
      (rows) => _onceCopied(db, [
        for (final row in rows)
          _summary(row.readTable(db.circles), row.read(count)),
      ]),
    );
  }

  Stream<List<LocalStudent>?> watchStudents(int circleId) {
    final db = _db;
    if (db == null) return const Stream.empty();
    return (db.select(db.students)
          ..where((s) => s.circleId.equals(circleId))
          ..orderBy([(s) => OrderingTerm.asc(s.rowId)]))
        .watch()
        .asyncMap((students) => _onceCopied(db, students));
  }

  /// The circle the user teaches this student in, or null.
  Future<int?> circleOf(int studentId) async {
    final db = _db;
    if (db == null) return null;
    final query =
        db.select(db.students).join([
            innerJoin(
              db.circles,
              db.circles.id.equalsExp(db.students.circleId),
            ),
          ])
          ..where(db.students.id.equals(studentId))
          ..where(db.circles.isHelper.equals(false))
          ..limit(1);
    return (await query.getSingleOrNull())?.readTable(db.circles).id;
  }

  static CircleSummary _summary(LocalCircle circle, int? students) =>
      CircleSummary(
        id: circle.id,
        name: circle.name,
        studentsCount: students ?? 0,
        isHelper: circle.isHelper,
        lessons: [for (final s in circle.schedules) Lesson.fromJson(s)],
      );

  /// An empty table before the first copy means "not known", not "none".
  static Future<List<T>?> _onceCopied<T>(AppDatabase db, List<T> items) async =>
      items.isNotEmpty || await db.readMeta(SnapshotMeta.updatedAt) != null
      ? items
      : null;
}

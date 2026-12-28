import 'package:flutter/foundation.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/push/push_source.dart';

/// What a notification is about. One added later still shows its text.
enum NotificationKind {
  recitation('recitation'),
  juzExam('juz_exam'),
  awqafExam('awqaf_exam'),
  attendanceReminder('attendance_reminder'),
  circleAssigned('circle_assigned'),
  helperGranted('helper_granted'),
  bugReport('bug_report'),
  announcement('announcement'),
  other('');

  const NotificationKind(this.code);
  final String code;

  static NotificationKind parse(Object? code) =>
      values.firstWhere((k) => k.code == code, orElse: () => other);
}

/// What a notification leads to, in the inbox and on the phone's own list.
@immutable
class NotificationTarget {
  const NotificationTarget({
    required this.kind,
    this.studentId,
    this.studentName = '',
    this.circleId,
    this.date,
  });

  factory NotificationTarget.ofPush(PushMessage message) => NotificationTarget(
    kind: NotificationKind.parse(message.kind),
    studentId: message.id('student_id'),
    circleId: message.id('circle_id'),
    date: message.data['date'] as String?,
  );

  final NotificationKind kind;
  final int? studentId;
  final String studentName;
  final int? circleId;

  /// The day a reminder is about, `yyyy-MM-dd`.
  final String? date;

  /// Null when there is nothing to open, or this user may not open it. The
  /// inbox has the whole text.
  String? locationFor(AccessContext access) {
    String? ifMay(String route, String location) =>
        RouteAccess.allows(route, access) ? location : null;

    switch (kind) {
      case NotificationKind.attendanceReminder:
        final id = circleId;
        return id == null
            ? ifMay(Routes.myCircles, Routes.myCircles)
            : ifMay(
                Routes.takeAttendance,
                Routes.takeAttendancePath(id, date: date),
              );
      case NotificationKind.circleAssigned || NotificationKind.helperGranted:
        return ifMay(Routes.myCircles, Routes.myCircles);
      case NotificationKind.bugReport:
        return ifMay(Routes.bugReports, Routes.bugReports);
      case NotificationKind.announcement:
        return null;
      case NotificationKind.recitation ||
          NotificationKind.juzExam ||
          NotificationKind.awqafExam ||
          NotificationKind.other:
        final id = studentId;
        if (id == null) return null;
        final exams =
            kind == NotificationKind.juzExam ||
                kind == NotificationKind.awqafExam
            ? ifMay(Routes.studentExams, Routes.studentExamsPath(id))
            : null;
        return exams ??
            ifMay(Routes.studentProfile, Routes.studentProfilePath(id));
    }
  }
}

/// One line of the inbox. The server writes its text.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.target,
    this.createdAt,
    this.isRead = false,
    this.isRevoked = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final kind = NotificationKind.parse(json['kind']);
    final data = json['data'] as Map? ?? const {};
    final student = data['student'] as Map? ?? const {};
    return AppNotification(
      id: json['id'] as String,
      kind: kind,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      target: NotificationTarget(
        kind: kind,
        studentId: student['id'] as int?,
        studentName: student['name'] as String? ?? '',
        circleId: data['circle_id'] as int?,
        date: data['date'] as String?,
      ),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      isRead: json['read_at'] != null,
      isRevoked: json['revoked_at'] != null,
    );
  }

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final NotificationTarget target;
  final DateTime? createdAt;
  final bool isRead;

  /// The recitation or the exam was deleted since. There is nothing to open.
  final bool isRevoked;

  AppNotification get asRead => AppNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    target: target,
    createdAt: createdAt,
    isRead: true,
    isRevoked: isRevoked,
  );
}

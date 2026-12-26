import 'package:flutter/foundation.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

/// What a notification is about. One added later still shows its text.
enum NotificationKind {
  recitation('recitation'),
  juzExam('juz_exam'),
  awqafExam('awqaf_exam'),
  other('');

  const NotificationKind(this.code);
  final String code;

  bool get isExam => this == juzExam || this == awqafExam;

  static NotificationKind parse(Object? code) =>
      values.firstWhere((k) => k.code == code, orElse: () => other);
}

/// The student a notification leads to.
@immutable
class NotificationTarget {
  const NotificationTarget({
    required this.kind,
    required this.studentId,
    this.studentName = '',
  });

  final NotificationKind kind;
  final int studentId;
  final String studentName;

  /// Null when this user may not open the student, or no longer may.
  String? locationFor(AccessContext access) {
    bool may(String route) => RouteAccess.allows(route, access);
    if (kind.isExam && may(Routes.studentExams)) {
      return Routes.studentExamsPath(studentId);
    }
    return may(Routes.studentProfile)
        ? Routes.studentProfilePath(studentId)
        : null;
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
    this.target,
    this.createdAt,
    this.isRead = false,
    this.isRevoked = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final kind = NotificationKind.parse(json['kind']);
    final student = switch (json['data']) {
      {'student': final Map<String, dynamic> student} => student,
      _ => null,
    };
    return AppNotification(
      id: json['id'] as String,
      kind: kind,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      target: student == null
          ? null
          : NotificationTarget(
              kind: kind,
              studentId: student['id'] as int,
              studentName: student['name'] as String? ?? '',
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
  final NotificationTarget? target;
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

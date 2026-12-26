import 'package:flutter/material.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/ui/labels.dart';

/// A queued save in the teacher's words.
extension OpLabels on OutboxOp {
  String get title => switch (type) {
    OpType.attendanceOpen || OpType.attendanceRecords => 'حضور',
    OpType.recitationCreate => 'تسميع',
    OpType.recitationUpdate => 'تعديل تسميع',
    OpType.recitationDelete => 'حذف تسميع',
    OpType.juzExamCreate => ExamType.parse(payload['exam_type']).label,
  };

  IconData get icon => switch (type) {
    OpType.attendanceOpen ||
    OpType.attendanceRecords => Icons.how_to_reg_rounded,
    OpType.juzExamCreate => Icons.quiz_rounded,
    _ => Icons.menu_book_rounded,
  };

  /// Whom or what it is about.
  String get subject => [?studentName, ?circleName].join('، ');

  /// What is in it, as far as it can be said in a line.
  String? get content => switch (type) {
    OpType.attendanceOpen => payload['date'] as String?,
    OpType.attendanceRecords => [
      ?payload['date'],
      arabicCount(
        (payload['records'] as List).length,
        one: 'طالب واحد',
        two: 'طالبان',
        few: 'طلاب',
        many: 'طالبًا',
      ),
    ].join('، '),
    OpType.recitationCreate ||
    OpType.recitationUpdate => recitationContent(payload),
    OpType.recitationDelete => null,
    OpType.juzExamCreate => _examContent(payload),
  };

  /// Why the server refused it, and what to do about it.
  String get refusalText => switch (RefusalReason.parse(reason)) {
    RefusalReason.tooOld =>
      'مضى على هذه العملية أكثر من أسبوع، فلم يعد الخادم يقبلها. '
          'سجّلها من جديد أو راجع الإدارة.',
    RefusalReason.serverError =>
      'حدث خطأ في الخادم. حاول مرة أخرى، وإن تكرر فأخبر الإدارة.',
    _ => message ?? 'لم يقبل الخادم هذه العملية.',
  };

  /// To send to the management when the teacher cannot solve it.
  String get shareText => [
    'عملية لم تُحفظ: $title',
    if (subject.isNotEmpty) subject,
    ?content,
    'سُجّلت: ${timeLabel(createdAt)}',
    if (state == OpState.rejected) 'السبب: $refusalText',
    'رقم العملية: $opId',
  ].join('\n');
}

String _examContent(Map<String, dynamic> payload) {
  final exam = ExamInput.fromJson(payload);
  final from = exam.fromJuz ?? exam.toJuz;
  return [
    if (from == exam.toJuz) 'الجزء $from' else 'الأجزاء $from–${exam.toJuz}',
    ?exam.rating?.label,
    ?scoreLabel(exam.score, exam.maxScore),
    ltr(exam.passedAt),
  ].join('، ');
}

/// Both sides of a conflict: the payload here, and the record there.
String recitationContent(Map<String, dynamic> json) {
  final recitation = RecitationModel.fromJson({
    'circle_id': 0,
    'student_id': 0,
    'client_uuid': '',
    ...json,
  });
  return [
    ?recitation.rangeLabel,
    ratingLabel(recitation.rating),
    if (recitation.recitedAt.isNotEmpty) ltr(recitation.recitedAt),
  ].join('، ');
}

/// `2026-12-24، 14:05` on the phone's own clock.
String timeLabel(DateTime time) {
  final local = time.toLocal();
  String two(int n) => '$n'.padLeft(2, '0');
  return '${ltr(isoDate(local))}، ${two(local.hour)}:${two(local.minute)}';
}

import 'package:flutter/foundation.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid_core/format/arabic_sort.dart';

/// One student in a session.
@immutable
class AttendanceRecordModel {
  const AttendanceRecordModel({
    required this.studentId,
    required this.studentName,
    required this.status,
    this.note,
    this.baseUpdatedAt,
  });

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRecordModel(
      studentId: json['student_id'] as int,
      studentName:
          (json['student'] as Map?)?['full_name'] as String? ?? removedStudent,
      status: json['status'] as String,
      note: json['note'] as String?,
      baseUpdatedAt: json['updated_at'] as String?,
    );
  }

  /// Records outlive the student: one deleted later has no name any more.
  static const removedStudent = 'طالب محذوف';

  final int studentId;
  final String studentName;

  /// `present`, `late`, `absent` or `excused`.
  final String status;
  final String? note;

  /// The server's version this phone started from. See [AttendanceRecords].
  final String? baseUpdatedAt;

  AttendanceRecordModel withStatus(String status) => AttendanceRecordModel(
    studentId: studentId,
    studentName: studentName,
    status: status,
    note: note,
    baseUpdatedAt: baseUpdatedAt,
  );
}

/// A circle's attendance on one day.
@immutable
class AttendanceSessionModel {
  const AttendanceSessionModel({
    required this.localId,
    required this.serverId,
    required this.circleId,
    required this.date,
    required this.status,
    this.openedBy,
    this.notes,
    this.records = const [],
    this.isDraft = false,
    this.sync = SyncMark.synced,
    this.parentsNotice,
  });

  factory AttendanceSessionModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int;
    return AttendanceSessionModel(
      localId: json['client_uuid'] as String? ?? serverLocalId(id),
      serverId: id,
      circleId: json['circle_id'] as int,
      date: json['date'] as String,
      openedBy: (json['opened_by'] as Map?)?['name'] as String?,
      status: json['status'] as String,
      notes: json['notes'] as String?,
      records: [
        for (final record in json['records'] as List? ?? const [])
          AttendanceRecordModel.fromJson(record as Map<String, dynamic>),
      ],
      parentsNotice: ParentsNotice.from(json['parents_notice'], sessionId: id),
    );
  }

  /// Its id on this phone, also before the server has it.
  final String localId;
  final int? serverId;
  final int circleId;

  /// `yyyy-MM-dd`
  final String date;

  /// Null when this phone does not know.
  final String? openedBy;
  final String status;
  final String? notes;
  final List<AttendanceRecordModel> records;

  /// Being marked on this phone and not saved yet.
  final bool isDraft;
  final SyncMark sync;

  /// Null when it did not come from the server just now.
  final ParentsNotice? parentsNotice;

  bool get isLocked => status == 'locked';

  /// A conflict has to be decided first, or the decision would be lost.
  bool get canEdit => !isLocked && sync != SyncMark.conflict;

  int countOf(String status) =>
      records.where((record) => record.status == status).length;

  List<AttendanceRecordModel> get sortedRecords =>
      ArabicSort.byName(records, (record) => record.studentName);

  AttendanceSessionModel copyWith({
    String? localId,
    List<AttendanceRecordModel>? records,
    SyncMark? sync,
  }) => AttendanceSessionModel(
    localId: localId ?? this.localId,
    serverId: serverId,
    circleId: circleId,
    date: date,
    openedBy: openedBy,
    status: status,
    notes: notes,
    records: records ?? this.records,
    isDraft: isDraft,
    sync: sync ?? this.sync,
    parentsNotice: parentsNotice,
  );

  /// The records whose mark or note is not the same as in [original].
  List<AttendanceRecordModel> changedSince(AttendanceSessionModel original) {
    final before = {for (final r in original.records) r.studentId: r};
    return [
      for (final r in records)
        if (before[r.studentId]?.status != r.status ||
            before[r.studentId]?.note != r.note)
          r,
    ];
  }
}

/// How far a circle's attendance is on one day.
@immutable
class DayAttendance {
  const DayAttendance({
    required this.localId,
    required this.isDraft,
    required this.attended,
    required this.total,
  });

  final String localId;

  /// Begun and not saved yet.
  final bool isDraft;

  /// Present, also when late.
  final int attended;
  final int total;
}

import 'package:flutter/foundation.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/shared/quran/page_range.dart';

/// Which recitation an edit or a deletion is about.
@immutable
class RecitationRef {
  const RecitationRef({
    required this.localId,
    this.serverId,
    this.teacherId,
    this.updatedAt,
  });

  /// From the payload of an edit that did not go through.
  factory RecitationRef.fromPayload(
    String localId,
    Map<String, dynamic> payload,
  ) => RecitationRef(
    localId: localId,
    serverId: payload['id'] as int?,
    updatedAt: payload['base_updated_at'] as String?,
  );

  final String localId;

  /// Null while the server has not answered yet. It knows [localId] then.
  final int? serverId;
  final int? teacherId;

  /// The version the teacher saw. The server uses it to tell whether someone
  /// else changed the recitation since.
  final String? updatedAt;

  Map<String, dynamic> toPayload() => {
    if (serverId != null) 'id': serverId else 'client_uuid': localId,
    'base_updated_at': ?updatedAt,
  };
}

/// One recitation, from the server or from this phone.
@immutable
class RecitationModel {
  const RecitationModel({
    required this.localId,
    required this.serverId,
    required this.circleId,
    required this.studentId,
    required this.recitationType,
    required this.rating,
    required this.recitedAt,
    this.cycleId,
    this.teacherId,
    this.studentName,
    this.teacherName,
    this.pages,
    this.surahId,
    this.fromAyah,
    this.toAyah,
    this.pointsAwarded,
    this.notes,
    this.updatedAt,
    this.sync = SyncMark.synced,
  });

  /// The server's fields. Lists carry the names, the local copy does not.
  factory RecitationModel.fromJson(
    Map<String, dynamic> json, {
    String? localId,
    String? studentName,
    String? teacherName,
    SyncMark sync = SyncMark.synced,
  }) {
    final id = json['id'] as int?;
    return RecitationModel(
      localId: localId ?? json['client_uuid'] as String? ?? serverLocalId(id!),
      serverId: id,
      cycleId: json['cycle_id'] as int?,
      circleId: json['circle_id'] as int,
      studentId: json['student_id'] as int,
      teacherId: json['teacher_id'] as int?,
      studentName:
          (json['student'] as Map?)?['full_name'] as String? ?? studentName,
      teacherName: (json['teacher'] as Map?)?['name'] as String? ?? teacherName,
      recitationType: json['recitation_type'] as String? ?? 'pages',
      pages: _pages(json),
      surahId: json['surah_id'] as int?,
      fromAyah: json['from_ayah'] as int?,
      toAyah: json['to_ayah'] as int?,
      rating: json['rating'] as String? ?? 'good',
      pointsAwarded: json['points_awarded'] as int?,
      recitedAt: json['recited_at'] as String? ?? '',
      notes: json['notes'] as String?,
      updatedAt: json['updated_at'] as String?,
      sync: sync,
    );
  }

  static PageRange? _pages(Map<String, dynamic> json) {
    final from = json['from_page'] as int?;
    final to = json['to_page'] as int?;
    if (from == null || to == null) return null;
    return PageRange(
      from,
      to,
      fromHalf: PageHalf.parse(json['from_half']),
      toHalf: PageHalf.parse(json['to_half']),
    );
  }

  final String localId;
  final int? serverId;
  final int? cycleId;
  final int circleId;
  final int studentId;
  final int? teacherId;
  final String? studentName;

  /// Null in the local copy of another teacher's recitation.
  final String? teacherName;

  /// `pages`, `surah` or `ayah_range`.
  final String recitationType;
  final PageRange? pages;
  final int? surahId;
  final int? fromAyah;
  final int? toAyah;

  /// `good`, `very_good`, `excellent` or `failed`.
  final String rating;

  /// Null until the server has counted them.
  final int? pointsAwarded;
  final String recitedAt;
  final String? notes;

  /// Which version this is. Null until the server has answered.
  final String? updatedAt;
  final SyncMark sync;

  bool get isPages => recitationType == 'pages';

  RecitationRef get ref => RecitationRef(
    localId: localId,
    serverId: serverId,
    teacherId: teacherId,
    updatedAt: updatedAt,
  );
}

import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';

/// `off` is also what a state added later means to this version: nothing the
/// teacher has to see or decide.
enum ParentsNoticeState { none, unlinked, off, held, scheduled, sent }

enum ParentsNoticeAction { send, hold, resume }

/// What becomes of telling the parents of absent and late students. It goes by
/// itself some minutes after the marks are saved.
@immutable
class ParentsNotice {
  const ParentsNotice({
    required this.state,
    required this.sessionId,
    this.absent = 0,
    this.late = 0,
    this.reachable = 0,
    this.sendAt,
  });

  static ParentsNotice? from(Object? json, {required int sessionId}) =>
      json is! Map
      ? null
      : ParentsNotice(
          state:
              ParentsNoticeState.values.asNameMap()[json['state']] ??
              ParentsNoticeState.off,
          sessionId: sessionId,
          absent: asInt(json['absent']),
          late: asInt(json['late']),
          reachable: asInt(json['reachable']),
          sendAt: DateTime.tryParse(json['send_at'] as String? ?? ''),
        );

  final ParentsNoticeState state;
  final int sessionId;
  final int absent;
  final int late;

  /// Students with a parent in the app.
  final int reachable;
  final DateTime? sendAt;

  /// Whether there is something to say about it at all.
  bool get isShown => switch (state) {
    ParentsNoticeState.held ||
    ParentsNoticeState.scheduled ||
    ParentsNoticeState.sent => true,
    _ => false,
  };

  String text(DateTime now) {
    final about = switch ((absent > 0, late > 0)) {
      (true, true) => 'الغياب والتأخر',
      (false, true) => 'التأخر',
      _ => 'الغياب',
    };
    final whom = arabicCount(
      reachable,
      one: 'أهل طالب واحد',
      two: 'أهل طالبين',
      few: 'طلاب',
      many: 'طالبًا',
    );
    final parents = reachable > 2 ? 'أهل $whom' : whom;
    return switch (state) {
      ParentsNoticeState.held =>
        'لن يصل إشعار $about إلى الأهل. يبقى ظاهرًا في تطبيقهم.',
      ParentsNoticeState.sent => 'أُرسل إشعار $about إلى $parents.',
      _ => 'يصل إشعار $about إلى $parents ${_when(now)}.',
    };
  }

  String _when(DateTime now) {
    final at = sendAt?.toLocal();
    if (at == null || !at.isAfter(now)) return 'بعد قليل';
    final hour = at.hour.toString().padLeft(2, '0');
    final minute = at.minute.toString().padLeft(2, '0');
    final day = isoDate(at) == isoDate(now) ? '' : 'غدًا ';
    return '$dayالساعة ${ltr('$hour:$minute')}';
  }
}

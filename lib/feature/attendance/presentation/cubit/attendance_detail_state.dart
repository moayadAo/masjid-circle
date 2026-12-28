import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid_core/error/failure.dart';

enum AttendanceStep { loading, ready, saving, saved, discarded }

class AttendanceDetailState {
  const AttendanceDetailState({
    this.step = AttendanceStep.loading,
    this.session,
    this.loadFailure,
    this.outcome,
    this.parentsNotice,
  });

  final AttendanceStep step;

  /// As marked on screen.
  final AttendanceSessionModel? session;
  final Failure? loadFailure;

  /// What became of the last save.
  final SaveOutcome? outcome;

  /// What the parents will hear about it. Only right after a save.
  final ParentsNotice? parentsNotice;
}

import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';

enum AttendanceStep { loading, ready, saving, saved, discarded }

class AttendanceDetailState {
  const AttendanceDetailState({
    this.step = AttendanceStep.loading,
    this.session,
    this.loadFailure,
    this.outcome,
  });

  final AttendanceStep step;

  /// As marked on screen.
  final AttendanceSessionModel? session;
  final Failure? loadFailure;

  /// What became of the last save.
  final SaveOutcome? outcome;
}

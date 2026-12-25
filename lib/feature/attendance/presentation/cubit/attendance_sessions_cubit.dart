import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/network/submission_key.dart';
import 'package:masjid/feature/attendance/data_source/model/attendance_models.dart';
import 'package:masjid/feature/attendance/data_source/remote/attendance_service.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_state.dart';

class AttendanceSessionsCubit extends Cubit<AttendanceSessionsState> {
  final AttendanceService attendanceService;

  final SubmissionKey _submissionKey;
  final SubmitCooldown _cooldown = SubmitCooldown();

  AttendanceSessionsCubit({
    required this.attendanceService,
    SubmissionKey? submissionKey,
  }) : _submissionKey = submissionKey ?? SubmissionKey(),
       super(AttendanceSessionsInitialState());

  final List<AttendanceSessionModel> _sessions = [];
  int _currentPage = 1;
  bool _hasNextPage = true;
  int? _circleId;

  // ── Load first page ───────────────────────────────────────
  Future<void> loadSessions({required int circleId}) async {
    _circleId = circleId;
    _sessions.clear();
    _currentPage = 1;
    _hasNextPage = true;

    emit(AttendanceSessionsLoadingState());
    final result = await attendanceService.getCircleSessions(
      circleId: circleId,
      page: _currentPage,
    );
    result.fold(
      (failure) =>
          emit(AttendanceSessionsFailureState(errMessage: failure.message)),
      (data) {
        _sessions.addAll(data.items);
        _hasNextPage = data.meta.hasNextPage;
        emit(
          AttendanceSessionsSuccessState(
            sessions: List.from(_sessions),
            meta: data.meta,
          ),
        );
      },
    );
  }

  // ── Load next page ────────────────────────────────────────
  Future<void> loadMore() async {
    if (!_hasNextPage || _circleId == null) return;

    emit(
      AttendanceSessionsLoadMoreState(currentSessions: List.from(_sessions)),
    );

    _currentPage++;
    final result = await attendanceService.getCircleSessions(
      circleId: _circleId!,
      page: _currentPage,
    );
    result.fold(
      (failure) {
        _currentPage--; // rollback
        emit(AttendanceSessionsFailureState(errMessage: failure.message));
      },
      (data) {
        _sessions.addAll(data.items);
        _hasNextPage = data.meta.hasNextPage;
        emit(
          AttendanceSessionsSuccessState(
            sessions: List.from(_sessions),
            meta: data.meta,
          ),
        );
      },
    );
  }

  // ── Open (create) a new session ───────────────────────────
  Future<void> openSession({
    required int circleId,
    required String date,
    String? notes,
    int? scheduleId,
  }) async {
    if (state is OpenSessionLoadingState || _cooldown.active) return;

    final input = {
      'circle_id': circleId,
      'date': date,
      'notes': notes,
      'schedule_id': scheduleId,
    };
    emit(OpenSessionLoadingState());
    final result = await attendanceService.openSession(
      circleId: circleId,
      date: date,
      notes: notes,
      scheduleId: scheduleId,
      clientUuid: _submissionKey.keyFor(input),
    );
    if (isClosed) return;

    result.fold(
      (failure) {
        _submissionKey.onFailure(failure);
        _cooldown.onFailure(failure, () {
          if (!isClosed) emit(OpenSessionReadyState());
        });
        emit(
          OpenSessionFailureState(
            failure: failure,
            coolingDown: _cooldown.active,
            existingSession: _existingSession(failure, circleId, date),
          ),
        );
      },
      (session) {
        _submissionKey.clear();
        // Prepend new session to local list
        _sessions.insert(0, session);
        emit(OpenSessionSuccessState(session: session));
      },
    );
  }

  /// A circle has one session a day. When it is already open, and we know it,
  /// the teacher can go straight to it.
  AttendanceSessionModel? _existingSession(
    Failure failure,
    int circleId,
    String date,
  ) {
    if (failure.errorCode != 'attendance_session_exists') return null;
    for (final session in _sessions) {
      if (session.circleId == circleId && session.date == date) return session;
    }
    return null;
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

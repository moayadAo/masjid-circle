import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/network/submission_key.dart';
import 'package:masjid/feature/attendance/data_source/model/attendance_models.dart';
import 'package:masjid/feature/attendance/data_source/remote/attendance_service.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';

class AttendanceDetailCubit extends Cubit<AttendanceDetailState> {
  final AttendanceService attendanceService;

  final SubmissionKey _submissionKey;
  final SubmitCooldown _cooldown = SubmitCooldown();

  AttendanceDetailCubit({
    required this.attendanceService,
    SubmissionKey? submissionKey,
  }) : _submissionKey = submissionKey ?? SubmissionKey(),
       super(AttendanceDetailInitialState());

  AttendanceSessionModel? _session;
  AttendanceSessionModel? get session => _session;

  // ── Load session (from API or prefilled after creation) ──
  Future<void> loadSession({required int sessionId}) async {
    emit(LoadSessionLoadingState());
    final result = await attendanceService.getSession(sessionId: sessionId);
    result.fold(
      (failure) => emit(LoadSessionFailureState(errMessage: failure.message)),
      (session) {
        _session = session;
        emit(LoadSessionSuccessState(session: session));
      },
    );
  }

  /// Called when session just got created — no need to fetch again
  void loadFromSession(AttendanceSessionModel session) {
    _session = session;
    emit(LoadSessionSuccessState(session: session));
  }

  // ── Optimistic local status change ───────────────────────
  void changeRecordStatus({required int studentId, required String newStatus}) {
    if (_session == null) return;
    for (final record in _session!.records) {
      if (record.studentId == studentId) {
        record.status = newStatus;
        break;
      }
    }
    emit(RecordStatusChangedState(session: _session!));
  }

  // ── Bulk submit all records ───────────────────────────────
  Future<void> submitAllRecords() async {
    final session = _session;
    if (session == null) return;
    if (state is SubmitRecordsLoadingState || _cooldown.active) return;

    final input = {
      'session_id': session.id,
      'records': session.records.map((r) => r.toRequestJson()).toList(),
    };
    emit(SubmitRecordsLoadingState());
    final result = await attendanceService.submitRecords(
      sessionId: session.id,
      records: session.records,
      idempotencyKey: _submissionKey.keyFor(input),
    );
    if (isClosed) return;
    result.fold(_onSubmitFailure, (updatedSession) {
      _submissionKey.clear();
      _session = updatedSession;
      emit(SubmitRecordsSuccessState(session: updatedSession));
    });
  }

  // ── Update single record (PATCH) — used for quick tap ────
  Future<void> updateSingleRecord({
    required int recordId,
    required String status,
    String? note,
  }) async {
    emit(UpdateRecordLoadingState(recordId: recordId));
    final result = await attendanceService.updateSingleRecord(
      recordId: recordId,
      status: status,
      note: note,
    );
    result.fold(
      (failure) => emit(UpdateRecordFailureState(errMessage: failure.message)),
      (updatedRecord) {
        // Patch locally
        if (_session != null) {
          for (var i = 0; i < _session!.records.length; i++) {
            if (_session!.records[i].id == recordId) {
              _session!.records[i].status = updatedRecord.status;
              _session!.records[i].note = updatedRecord.note;
              break;
            }
          }
        }
        emit(UpdateRecordSuccessState(record: updatedRecord));
      },
    );
  }

  // ── Bulk update session + records (PATCH session) ────────
  Future<void> updateSessionBulk({String? date, String? notes}) async {
    if (_session == null) return;
    emit(SubmitRecordsLoadingState());
    final result = await attendanceService.updateSession(
      sessionId: _session!.id,
      date: date,
      notes: notes,
      records: _session!.records,
    );
    result.fold(_onSubmitFailure, (updatedSession) {
      _session = updatedSession;
      emit(SubmitRecordsSuccessState(session: updatedSession));
    });
  }

  // The marks stay on screen, so the teacher can simply save again.
  void _onSubmitFailure(Failure failure) {
    _submissionKey.onFailure(failure);
    _cooldown.onFailure(failure, () {
      if (!isClosed && _session != null) {
        emit(RecordStatusChangedState(session: _session!));
      }
    });
    emit(
      SubmitRecordsFailureState(
        errMessage: failure.message,
        coolingDown: _cooldown.active,
      ),
    );
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';

/// Marking one session.
class AttendanceDetailCubit extends Cubit<AttendanceDetailState> {
  AttendanceDetailCubit({required this.repository, required this.localId})
    : super(const AttendanceDetailState());

  final AttendanceRepository repository;
  final String localId;

  AttendanceSessionModel? _original;

  bool get hasUnsavedChanges {
    final session = state.session;
    final original = _original;
    return session != null &&
        original != null &&
        !session.isDraft &&
        session.changedSince(original).isNotEmpty;
  }

  Future<void> load() async {
    emit(const AttendanceDetailState());
    final result = await repository.session(localId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        AttendanceDetailState(step: AttendanceStep.ready, loadFailure: failure),
      ),
      (session) {
        _original = session;
        emit(
          AttendanceDetailState(step: AttendanceStep.ready, session: session),
        );
      },
    );
  }

  Future<void> mark(int studentId, String status) async {
    final session = state.session;
    if (session == null || !session.canEdit) return;
    if (state.step != AttendanceStep.ready) return;
    final marked = session.copyWith(
      records: [
        for (final r in session.records)
          r.studentId == studentId ? r.withStatus(status) : r,
      ],
    );
    emit(AttendanceDetailState(step: AttendanceStep.ready, session: marked));
    if (session.isDraft) {
      await repository.keepDraftMark(localId, studentId, status);
    }
  }

  Future<void> save() async {
    final session = state.session;
    final original = _original;
    if (session == null || original == null) return;
    if (state.step != AttendanceStep.ready || !session.canEdit) return;

    emit(AttendanceDetailState(step: AttendanceStep.saving, session: session));
    final outcome = await repository.save(session, original);
    if (isClosed) return;
    emit(
      AttendanceDetailState(
        // After a refusal the marks stay on screen, ready to save again.
        step: outcome is SaveRefused
            ? AttendanceStep.ready
            : AttendanceStep.saved,
        session: session,
        outcome: outcome,
      ),
    );
  }

  Future<void> discardDraft() async {
    await repository.discardDraft(localId);
    if (!isClosed) {
      emit(const AttendanceDetailState(step: AttendanceStep.discarded));
    }
  }
}

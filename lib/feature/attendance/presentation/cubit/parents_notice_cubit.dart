import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid_core/error/failure.dart';

@immutable
class ParentsNoticeViewState {
  const ParentsNoticeViewState(this.notice, {this.busy = false, this.failure});

  final ParentsNotice notice;
  final bool busy;

  /// Why the last press changed nothing.
  final Failure? failure;
}

/// Sending the parents' notice at once, holding it back, or neither.
class ParentsNoticeCubit extends Cubit<ParentsNoticeViewState> {
  ParentsNoticeCubit({
    required this.repository,
    required ParentsNotice notice,
    this.now = DateTime.now,
  }) : super(ParentsNoticeViewState(notice));

  final AttendanceRepository repository;
  final DateTime Function() now;

  Future<void> change(ParentsNoticeAction action) async {
    if (state.busy) return;
    final before = state.notice;
    emit(ParentsNoticeViewState(before, busy: true));
    final result = await repository.changeNotice(before.sessionId, action);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ParentsNoticeViewState(before, failure: failure),
        ParentsNoticeViewState.new,
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid_core/format/arabic_format.dart';

@immutable
class TodayState {
  const TodayState({
    required this.day,
    this.byCircle = const {},
    this.opening,
    this.opened,
  });

  final DateTime day;

  /// Circles without attendance today are not in it.
  final Map<int, DayAttendance> byCircle;

  /// The circle whose attendance is being opened.
  final int? opening;

  /// What came of the last opening. Only in the state right after it.
  final NewSession? opened;
}

/// Whether today's attendance is taken in each circle, and the short way to
/// take it.
class TodayCubit extends Cubit<TodayState> {
  TodayCubit({required this.repository})
    : super(TodayState(day: repository.engine.now().toLocal()));

  final AttendanceRepository repository;
  StreamSubscription<Map<int, DayAttendance>>? _attendance;

  /// Also after midnight, when the app stayed open.
  Future<void> watch() async {
    await _attendance?.cancel();
    if (isClosed) return;
    final day = repository.engine.now().toLocal();
    emit(TodayState(day: day));
    _attendance = repository
        .watchDay(isoDate(day))
        .listen(
          (byCircle) => emit(
            TodayState(day: day, byCircle: byCircle, opening: state.opening),
          ),
        );
  }

  /// Goes on with today's attendance, or begins it.
  Future<void> open(int circleId) async {
    if (state.opening != null) return;
    emit(
      TodayState(day: state.day, byCircle: state.byCircle, opening: circleId),
    );
    final result = await repository.start(
      circleId: circleId,
      date: isoDate(state.day),
    );
    if (isClosed) return;
    emit(TodayState(day: state.day, byCircle: state.byCircle, opened: result));
  }

  @override
  Future<void> close() async {
    await _attendance?.cancel();
    return super.close();
  }
}

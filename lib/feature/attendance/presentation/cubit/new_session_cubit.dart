import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';

class NewSessionState {
  const NewSessionState({this.starting = false, this.result});

  final bool starting;
  final NewSession? result;
}

/// The «إضافة جلسة» sheet.
class NewSessionCubit extends Cubit<NewSessionState> {
  NewSessionCubit({required this.repository}) : super(const NewSessionState());

  final AttendanceRepository repository;

  Future<void> start({
    required int circleId,
    required String date,
    String? notes,
  }) async {
    if (state.starting) return;
    emit(const NewSessionState(starting: true));
    final result = await repository.start(
      circleId: circleId,
      date: date,
      notes: notes,
    );
    if (!isClosed) emit(NewSessionState(result: result));
  }

  /// The teacher picked another day: the old answer no longer applies.
  void dateChanged() => emit(const NewSessionState());
}

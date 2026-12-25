import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitation_state.dart';

import '../../data/student_lookup_repository.dart';

class RecitationCubit extends Cubit<RecitationState> {
  final StudentLookupRepository repository;

  RecitationCubit({required this.repository}) : super(RecitationInitial());

  /// Used by both QR scan result and manual student-id submit.
  Future<void> lookupStudent(String publicCode) async {
    if (publicCode.trim().isEmpty) {
      emit(RecitationFailure(errMessage: 'الرجاء إدخال رقم الطالب'));
      return;
    }

    emit(RecitationLoading());

    final response = await repository.byCode(publicCode.trim());
    if (isClosed) return;

    response.fold(
      (failure) => emit(RecitationFailure(errMessage: failure.message)),
      (data) => emit(RecitationSuccess(data: data)),
    );
  }

  void resetState() => emit(RecitationInitial());
}

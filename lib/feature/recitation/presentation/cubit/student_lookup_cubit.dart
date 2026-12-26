import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/error/failure.dart';

sealed class LookupState<T> {
  const LookupState();
}

class LookupIdle<T> extends LookupState<T> {
  const LookupIdle();
}

class LookupSearching<T> extends LookupState<T> {
  const LookupSearching();
}

class LookupFound<T> extends LookupState<T> {
  const LookupFound(this.student);
  final T student;
}

class LookupFailed<T> extends LookupState<T> {
  const LookupFailed(this.failure, {required this.code});
  final Failure failure;

  /// What was looked up, to try it again.
  final String code;
}

/// Finds one student by the code on their card, scanned or typed.
class StudentLookupCubit<T> extends Cubit<LookupState<T>> {
  StudentLookupCubit(this._find) : super(LookupIdle<T>());

  final Future<Either<Failure, T>> Function(String code) _find;

  Future<void> lookup(String text) async {
    final code = text.trim();
    // The camera may read the same card twice.
    if (code.isEmpty || state is LookupSearching<T>) return;
    emit(LookupSearching<T>());
    final result = await _find(code);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => LookupFailed<T>(failure, code: code),
        LookupFound<T>.new,
      ),
    );
  }
}

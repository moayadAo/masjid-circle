import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/submit_cooldown.dart';

@immutable
class SubmitState {
  const SubmitState({this.sending = false, this.waiting = false, this.failure});

  final bool sending;

  /// The server asked us not to try again yet.
  final bool waiting;
  final Failure? failure;

  bool get canSubmit => !sending && !waiting;
}

/// Sends one form of the account: once at a time, and not while the server
/// asked us to wait.
class SubmitCubit extends Cubit<SubmitState> {
  SubmitCubit() : super(const SubmitState());

  final _cooldown = SubmitCooldown();

  /// The answer, or null when it failed or was not sent.
  Future<T?> submit<T>(Future<Either<Failure, T>> Function() send) async {
    if (!state.canSubmit) return null;
    emit(const SubmitState(sending: true));
    final result = await send();
    if (isClosed) return result.fold((_) => null, (answer) => answer);
    return result.fold(
      (failure) {
        _cooldown.onFailure(failure, _afterWait);
        emit(SubmitState(waiting: _cooldown.active, failure: failure));
        return null;
      },
      (answer) {
        emit(const SubmitState());
        return answer;
      },
    );
  }

  void _afterWait() {
    if (!isClosed) emit(const SubmitState());
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

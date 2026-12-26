import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/error/failure.dart';

@immutable
class RemoteState<T> {
  const RemoteState({this.data, this.loading = false, this.failure});

  /// The last answer. It stays on screen while a newer one is fetched.
  final T? data;
  final bool loading;
  final Failure? failure;
}

/// One thing that only the server knows, such as a budget or a profile.
class RemoteCubit<T> extends Cubit<RemoteState<T>> {
  RemoteCubit(this._fetch) : super(RemoteState<T>());

  final Future<Either<Failure, T>> Function() _fetch;

  /// Grows with every change: an older answer that comes late is ignored.
  int _version = 0;

  Future<void> load() async {
    final version = ++_version;
    emit(RemoteState(data: state.data, loading: true));
    final result = await _fetch();
    if (isClosed || version != _version) return;
    emit(
      result.fold(
        (failure) => RemoteState(data: state.data, failure: failure),
        (data) => RemoteState(data: data),
      ),
    );
  }

  /// Forgets everything, like when someone else signs in.
  void clear() {
    if (isClosed) return;
    _version++;
    emit(RemoteState<T>());
  }

  /// A newer value that came with the answer to something else.
  void replace(T data) {
    if (isClosed) return;
    _version++;
    emit(RemoteState(data: data));
  }
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/list_state.dart';

/// A list that lives on this phone. The server only brings it up to date.
abstract class LiveListCubit<T> extends Cubit<ListState<T>> {
  LiveListCubit() : super(ListState<T>());

  /// Null until the first copy is there.
  Stream<List<T>?> watch();

  Future<Failure?> fetch();

  StreamSubscription<List<T>?>? _items;

  Future<void> load() async {
    await _items?.cancel();
    emit(ListState<T>(loading: true));
    _items = watch().listen((items) {
      if (!isClosed && items != null) emit(state.copyWith(items: items));
    });
    await refresh();
  }

  Future<void> refresh() async {
    final failure = await fetch();
    if (isClosed) return;
    emit(
      state.copyWith(
        // The server answered and nothing came: there is nothing.
        items: failure == null ? state.items ?? <T>[] : null,
        loading: false,
        failure: () => failure,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _items?.cancel();
    return super.close();
  }
}

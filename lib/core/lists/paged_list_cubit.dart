import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/list_state.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// A list that shows the copy on this phone at once, then the server's pages.
///
/// Without a connection the local copy stays, with the reason in the state.
abstract class PagedListCubit<T> extends Cubit<ListState<T>> {
  PagedListCubit({Stream<void>? changes}) : super(ListState<T>()) {
    _changes = changes?.listen((_) => _onChange());
  }

  /// What this phone has, or null when it has nothing to go by.
  Future<List<T>?> localItems();

  Future<Either<Failure, PaginatedResult<T>>> fetchPage(int page);

  /// Puts the saves the server does not have yet into its answer.
  Future<List<T>> withLocalChanges(List<T> server);

  StreamSubscription<void>? _changes;
  List<T> _server = [];
  int _page = 0;

  /// Grows with every load: a late answer to an older one is ignored.
  int _load = 0;

  Future<void> load() async {
    emit(ListState<T>(loading: true));
    final local = await localItems();
    if (isClosed) return;
    if (local != null && local.isNotEmpty) {
      emit(state.copyWith(items: local));
    }
    await _loadFirst(local);
  }

  /// Pull to refresh: what is on screen stays until the answer comes, and also
  /// when none comes. Unless [keep] is false, because something else is asked.
  Future<void> refresh({bool keep = true}) async =>
      _loadFirst(await localItems(), keep: keep);

  Future<void> _loadFirst(List<T>? local, {bool keep = false}) async {
    final load = ++_load;
    final result = await fetchPage(1);
    if (isClosed || load != _load) return;
    await result.fold(
      (failure) async {
        if (keep && local == null && state.items != null) {
          return emit(
            state.copyWith(loadingMore: false, failure: () => failure),
          );
        }
        _page = 0;
        _server = [];
        emit(ListState(items: local, failure: failure));
      },
      (page) async {
        _page = 1;
        _server = page.items;
        final items = await withLocalChanges(_server);
        if (isClosed || load != _load) return;
        emit(ListState(items: items, hasNext: page.meta.hasNextPage));
      },
    );
  }

  Future<void> loadMore() async {
    if (_page == 0 || !state.hasNext || state.loadingMore) return;
    final load = _load;
    emit(state.copyWith(loadingMore: true, failure: () => null));
    final result = await fetchPage(_page + 1);
    if (isClosed || load != _load) return;
    await result.fold(
      (failure) async =>
          emit(state.copyWith(loadingMore: false, failure: () => failure)),
      (page) async {
        _page++;
        _server = [..._server, ...page.items];
        final items = await withLocalChanges(_server);
        if (isClosed || load != _load) return;
        emit(ListState(items: items, hasNext: page.meta.hasNextPage));
      },
    );
  }

  Future<void> _onChange() async {
    if (isClosed || state.items == null) return;
    // Further down, only the marks change: the reader keeps their place.
    if (_page <= 1) return refresh();
    final load = _load;
    final items = await withLocalChanges(_server);
    if (!isClosed && load == _load) emit(state.copyWith(items: items));
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/live_list_cubit.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/shared/models/pagination_model.dart';

typedef _Page = Either<Failure, PaginatedResult<int>>;

_Page _page(List<int> items, {bool more = false}) => Right(
  PaginatedResult(
    items: items,
    meta: PaginationMeta.of({
      'meta': {
        'pagination': {
          'current_page': 1,
          'per_page': 2,
          'total': 9,
          'last_page': more ? 2 : 1,
          'pages_count': more ? 2 : 1,
          'has_next_page': more,
        },
      },
    }),
  ),
);

class _Numbers extends PagedListCubit<int> {
  _Numbers({this.local, super.changes});

  List<int>? local;
  List<int> unsent = [];
  Future<_Page> Function(int page) server = (_) async => _page([1, 2]);

  @override
  Future<List<int>?> localItems() async => local;
  @override
  Future<_Page> fetchPage(int page) => server(page);
  @override
  Future<List<int>> withLocalChanges(List<int> server) async => [
    ...unsent,
    ...server,
  ];
}

class _Live extends LiveListCubit<int> {
  _Live(this.items, this.failure);
  final Stream<List<int>?> items;
  final Failure? failure;

  @override
  Stream<List<int>?> watch() => items;
  @override
  Future<Failure?> fetch() async => failure;
}

void main() {
  test(
    'shows the local copy first, then the server with unsent work',
    () async {
      final cubit = _Numbers(local: [7])..unsent = [9];
      final seen = <List<int>?>[];
      final sub = cubit.stream.listen((s) => seen.add(s.items));
      await cubit.load();
      await pumpEventQueue();
      expect(seen, [
        null,
        [7],
        [9, 1, 2],
      ]);
      await sub.cancel();
      await cubit.close();
    },
  );

  test('without a connection the copy stays, with the reason', () async {
    final cubit = _Numbers(local: [7])
      ..server = (_) async => const Left(OfflineFailure());
    await cubit.load();
    expect(cubit.state.items, [7]);
    expect(cubit.state.failure, isA<OfflineFailure>());
    await cubit.close();
  });

  test(
    'a failed refresh keeps what is on screen, unless told not to',
    () async {
      final cubit = _Numbers()..server = (_) async => _page([1, 2], more: true);
      await cubit.load();
      cubit.server = (_) async => const Left(OfflineFailure());
      await cubit.refresh();
      expect(cubit.state.items, [1, 2]);
      expect(cubit.state.failure, isA<OfflineFailure>());
      // And the reader can go on from there.
      cubit.server = (page) async => _page([page]);
      await cubit.loadMore();
      expect(cubit.state.items, [1, 2, 2]);

      cubit.server = (_) async => const Left(OfflineFailure());
      await cubit.refresh(keep: false);
      expect(cubit.state.items, isNull);
      await cubit.close();
    },
  );

  test('more pages are added; a failed one can be asked for again', () async {
    final cubit = _Numbers()..server = (_) async => _page([1, 2], more: true);
    await cubit.load();
    cubit.server = (_) async => const Left(OfflineFailure());
    await cubit.loadMore();
    expect(cubit.state.items, [1, 2]);
    expect(cubit.state.hasNext, isTrue);
    cubit.server = (page) async => _page([page]);
    await cubit.loadMore();
    expect(cubit.state.items, [1, 2, 2]);
    expect(cubit.state.hasNext, isFalse);
    await cubit.close();
  });

  test('a late answer to an older load is ignored', () async {
    final slow = Completer<_Page>();
    final cubit = _Numbers()..server = (_) => slow.future;
    final first = cubit.load();
    await pumpEventQueue();
    cubit.server = (_) async => _page([5]);
    await cubit.load();
    slow.complete(_page([1]));
    await first;
    expect(cubit.state.items, [5]);
    await cubit.close();
  });

  test('a save elsewhere shows up without a reload', () async {
    final changes = StreamController<void>();
    final cubit = _Numbers(changes: changes.stream);
    await cubit.load();
    cubit.unsent = [3];
    changes.add(null);
    await pumpEventQueue();
    expect(cubit.state.items, [3, 1, 2]);
    await cubit.close();
    await changes.close();
  });

  test('a live list tells "nothing yet" from "nothing"', () async {
    final offline = _Live(Stream.value(null), const OfflineFailure());
    await offline.load();
    expect(offline.state.items, isNull);
    expect(offline.state.failure, isA<OfflineFailure>());
    await offline.close();

    final empty = _Live(Stream.value(null), null);
    await empty.load();
    expect(empty.state.items, isEmpty);
    await empty.close();
  });
}

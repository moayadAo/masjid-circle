import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/paged_list_cubit.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';

class FeedCubit extends PagedListCubit<FeedEvent> {
  FeedCubit(this.repository);

  final FeedRepository repository;

  /// Read here, whether the pages on screen say so yet or not.
  final _read = <int>{};

  /// Those the server knows about. A newer first page speaks for itself: an
  /// event that was corrected is news again.
  final _confirmed = <int>{};

  @override
  Future<List<FeedEvent>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<FeedEvent>>> fetchPage(int page) {
    if (page == 1) {
      _read.removeAll(_confirmed);
      _confirmed.clear();
    }
    return repository.events(page: page);
  }

  @override
  Future<List<FeedEvent>> withLocalChanges(List<FeedEvent> server) async =>
      _marked(server);

  /// Shown as read at once. If the server was not reached it is unread again
  /// the next time the list is loaded.
  Future<void> read(FeedEvent event) async {
    if (event.isRead || !_read.add(event.id)) return;
    _show();
    final result = await repository.read(event.id);
    result.fold((_) => _read.remove(event.id), (_) => _confirmed.add(event.id));
  }

  /// Null when done, otherwise why not.
  Future<Failure?> readAll() async {
    final result = await repository.readAll();
    return result.fold((failure) => failure, (_) {
      final ids = [for (final e in state.items ?? <FeedEvent>[]) e.id];
      _read.addAll(ids);
      _confirmed.addAll(ids);
      _show();
      return null;
    });
  }

  List<FeedEvent> _marked(List<FeedEvent> items) => [
    for (final e in items) _read.contains(e.id) ? e.asRead : e,
  ];

  void _show() {
    final items = state.items;
    if (!isClosed && items != null) {
      emit(state.copyWith(items: _marked(items)));
    }
  }
}

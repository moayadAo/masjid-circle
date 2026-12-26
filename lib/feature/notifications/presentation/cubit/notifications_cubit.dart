import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// The inbox. Only the server has it.
class NotificationsCubit extends PagedListCubit<AppNotification> {
  NotificationsCubit({required this.repository});

  final NotificationsRepository repository;

  /// Read here, whether the pages on screen say so yet or not.
  final _read = <String>{};
  bool unreadOnly = false;

  @override
  Future<List<AppNotification>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<AppNotification>>> fetchPage(
    int page,
  ) => repository.inbox(page: page, unreadOnly: unreadOnly);

  @override
  Future<List<AppNotification>> withLocalChanges(
    List<AppNotification> server,
  ) async => _marked(server);

  List<AppNotification> _marked(List<AppNotification> items) => [
    for (final n in items) _read.contains(n.id) ? n.asRead : n,
  ];

  Future<void> showUnreadOnly({required bool only}) {
    unreadOnly = only;
    return refresh(keep: false);
  }

  /// Shown as read at once. If the server was not reached it is unread again
  /// the next time the list is loaded.
  Future<void> read(AppNotification notification) async {
    if (notification.isRead || !_read.add(notification.id)) return;
    _show();
    final result = await repository.read(notification.id);
    if (result.isLeft()) _read.remove(notification.id);
  }

  /// Null when done, otherwise why not.
  Future<Failure?> readAll() async {
    final result = await repository.readAll();
    return result.fold((failure) => failure, (_) {
      _read.addAll([for (final n in state.items ?? const []) n.id as String]);
      _show();
      return null;
    });
  }

  void _show() {
    final items = state.items;
    if (!isClosed && items != null) {
      emit(state.copyWith(items: _marked(items)));
    }
  }
}

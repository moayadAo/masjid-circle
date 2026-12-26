import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';

/// The news about the children, and how many of them are unread.
class FeedRepository {
  FeedRepository({required this.api, required this.session});

  final ApiConsumer api;
  final GuardianSession session;

  final _unread = ValueNotifier(0);

  ValueListenable<int> get unread => _unread;

  Future<Either<Failure, PaginatedResult<FeedEvent>>> events({
    required int page,
    int perPage = 20,
  }) => _try(() async {
    final token = session.token;
    final response =
        await api.get(
              EndPoint.feed,
              queryParameter: {'page': page, 'per_page': perPage},
            )
            as Map<String, dynamic>;
    final count = (response['meta'] as Map?)?['unread_count'];
    // The answer may come after someone else signed in.
    if (count is int && token == session.token) _unread.value = count;
    return PaginatedResult(
      items: [
        for (final row in response['data'] as List)
          FeedEvent.fromJson(row as Map<String, dynamic>),
      ],
      meta: PaginationMeta.of(response),
    );
  });

  /// Without an answer the number stays.
  Future<void> refreshUnread() => events(page: 1, perPage: 1);

  Future<Either<Failure, Unit>> read(int id) => _try(() async {
    await api.post(EndPoint.readEvent(id));
    if (_unread.value > 0) _unread.value--;
    return unit;
  });

  Future<Either<Failure, Unit>> readAll() => _try(() async {
    await api.post(EndPoint.readAllEvents);
    _unread.value = 0;
    return unit;
  });

  /// Another person's number must not stay on the tab.
  void clear() => _unread.value = 0;

  Future<Either<Failure, T>> _try<T>(Future<T> Function() request) async {
    try {
      return Right(await request());
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

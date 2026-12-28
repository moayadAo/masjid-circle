import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/push/push_registration.dart';

/// The user's inbox on the server, and how many lines of it are unread.
class NotificationsRepository implements PushAccount {
  NotificationsRepository({required this.api});

  final ApiConsumer api;

  final _unread = ValueNotifier(0);

  /// The number on the bell. Follows every answer that carries it.
  ValueListenable<int> get unread => _unread;

  Future<Either<Failure, PaginatedResult<AppNotification>>> inbox({
    required int page,
    bool unreadOnly = false,
    int perPage = 20,
  }) => _ask(() async {
    final response =
        await api.get(
              EndPoint.notifications,
              queryParameter: {
                'page': page,
                'per_page': perPage,
                if (unreadOnly) 'unread': 1,
              },
            )
            as Map<String, dynamic>;
    return (
      PaginatedResult(
        items: [
          for (final row in response['data'] as List)
            AppNotification.fromJson(row as Map<String, dynamic>),
        ],
        meta: PaginationMeta.of(response),
      ),
      _countIn(response['meta']),
    );
  });

  /// Brings the number on the bell up to date. Without an answer it stays.
  Future<void> refreshUnread() => inbox(page: 1, perPage: 1);

  Future<Either<Failure, Unit>> read(String id) => _ask(() async {
    final response = await api.post(EndPoint.readNotification(id));
    return (unit, _countIn(response['meta']));
  });

  Future<Either<Failure, Unit>> readAll() => _ask(() async {
    final response = await api.post(EndPoint.readAllNotifications);
    return (unit, _countIn(response['data']));
  });

  /// Another person's number must not stay on the bell.
  void clear() => _unread.value = 0;

  @override
  String? get session => UserSession.token;

  @override
  bool get wantsPush => RouteAccess.hasInbox(UserSession.access);

  /// This phone gets the user's notifications from now on.
  @override
  Future<Either<Failure, Unit>> addDevice(String token) => _ask(() async {
    await api.post(
      EndPoint.devices,
      data: {'provider': 'fcm', 'platform': AppInfo.platform, 'token': token},
    );
    return (unit, null);
  });

  @override
  Future<Either<Failure, Unit>> removeDevice(String token) => _ask(() async {
    await api.delete(EndPoint.device(token));
    return (unit, null);
  });

  static int? _countIn(Object? part) => switch (part) {
    {'unread_count': final int count} => count,
    _ => null,
  };

  Future<Either<Failure, T>> _ask<T>(
    Future<(T, int?)> Function() request,
  ) async {
    final session = UserSession.token;
    try {
      final (result, count) = await request();
      // The answer may come after someone else signed in.
      if (count != null && session == UserSession.token) _unread.value = count;
      return Right(result);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/network/api/dio_consumer.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';

final getIt = GetIt.instance;

/// The time, so that tests can choose it.
typedef Now = DateTime Function();

void registerApp({
  required HiveHelper settings,
  required TokenStore vault,
  required String deviceId,
  Now now = DateTime.now,
  Dio? dio,
}) {
  getIt
    ..registerSingleton<Now>(now)
    ..registerSingleton(SessionEvents())
    ..registerSingleton(GuardianSession(settings: settings, vault: vault))
    ..registerSingleton<ApiConsumer>(
      DioConsumer(
        dio: dio ?? Dio(),
        events: getIt(),
        session: getIt<GuardianSession>(),
        headers: {'X-Device-Id': deviceId},
        logRequests: false,
      ),
    )
    ..registerSingleton(AccountRepository(api: getIt(), session: getIt()))
    ..registerSingleton(
      ChildrenRepository(api: getIt()),
      dispose: (repository) => repository.dispose(),
    )
    ..registerSingleton(FeedRepository(api: getIt(), session: getIt()))
    ..registerSingleton(
      ChildrenCubit(repository: getIt(), session: getIt()),
      dispose: (cubit) => cubit.close(),
    );
}

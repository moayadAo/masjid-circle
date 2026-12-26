import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/local_db/local_store.dart';
import 'package:masjid/core/local_db/open_database.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/network/api/dio_consumer.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';

void registerCore(GetIt getIt) {
  getIt
    ..registerLazySingleton<HiveHelper>(HiveHelper.new)
    ..registerLazySingleton<TokenStore>(SecureTokenStore.new)
    ..registerLazySingleton<SessionEvents>(SessionEvents.new)
    ..registerLazySingleton<Diagnostics>(Diagnostics.new)
    ..registerLazySingleton<ApiConsumer>(
      () => DioConsumer(
        dio: Dio(),
        events: getIt(),
        session: const UserApiSession(),
        onFailure: getIt<Diagnostics>().onFailure,
        quietPaths: const {EndPoint.me},
      ),
    )
    ..registerLazySingleton<SyncEngine>(
      () => SyncEngine(
        store: LocalStore(
          currentUserId: () => UserSession.userId,
          open: openUserDatabase,
          deleteFile: deleteUserDatabase,
        ),
        api: getIt(),
        connection: Connectivity().onConnectivityChanged.map(
          (networks) => networks.any((n) => n != ConnectivityResult.none),
        ),
      ),
    );
}

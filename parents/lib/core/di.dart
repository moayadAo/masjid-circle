import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/network/api/dio_consumer.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_core/push/push_source.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/home/home_tab.dart';
import 'package:masjid_parents/feature/notifications/devices_repository.dart';
import 'package:masjid_parents/feature/settings/data/preferences_repository.dart';
import 'package:url_launcher/url_launcher.dart';

final getIt = GetIt.instance;

/// The time, so that tests can choose it.
typedef Now = DateTime Function();

/// Opens a page in the browser. False when the phone could not.
typedef OpenPage = Future<bool> Function(Uri page);

Future<bool> _inBrowser(Uri page) =>
    launchUrl(page, mode: LaunchMode.externalApplication);

void registerApp({
  required HiveHelper settings,
  required TokenStore vault,
  required String deviceId,
  Now now = DateTime.now,
  PushSource push = const NoPush(),
  OpenPage openPage = _inBrowser,
  Dio? dio,
}) {
  getIt
    ..registerSingleton<Now>(now)
    ..registerSingleton<OpenPage>(openPage)
    ..registerSingleton<PushSource>(push)
    ..registerSingleton(HomeTabs())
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
    ..registerSingleton(
      PushRegistration(
        source: push,
        account: DevicesRepository(api: getIt(), guardian: getIt()),
      ),
      dispose: (registration) => registration.dispose(),
    )
    ..registerSingleton(
      AccountRepository(api: getIt(), session: getIt(), push: getIt()),
    )
    ..registerSingleton(PreferencesRepository(api: getIt()))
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

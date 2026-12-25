import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/dio_consumer.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/storage/hive_helper.dart';

Future<void> registerCore(GetIt getIt) async {
  getIt.registerLazySingleton<HiveHelper>(HiveHelper.new);
  getIt.registerLazySingleton<SessionEvents>(SessionEvents.new);
  getIt.registerLazySingleton<ApiConsumer>(
    () => DioConsumer(dio: Dio(), events: getIt()),
  );
}

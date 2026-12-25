import 'package:get_it/get_it.dart';
import 'package:masjid/core/di/register_blocs.dart';
import 'package:masjid/core/di/register_core.dart';
import 'package:masjid/core/di/register_services.dart';

final getIt = GetIt.instance;

void initServiceLocator() {
  registerCore(getIt);
  registerServices(getIt);
  registerBlocs(getIt);
}

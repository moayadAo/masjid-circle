import 'package:get_it/get_it.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';

/// Cubits shared by several screens. A cubit of one screen is created there.
void registerBlocs(GetIt getIt) => getIt.registerFactory<AuthCubit>(
  () => AuthCubit(authService: getIt(), engine: getIt(), push: getIt()),
);

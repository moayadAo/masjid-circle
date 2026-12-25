import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:provider/single_child_widget.dart';

List<SingleChildWidget> get appProviders => [
  BlocProvider<AuthCubit>(create: (_) => getIt<AuthCubit>()),
];

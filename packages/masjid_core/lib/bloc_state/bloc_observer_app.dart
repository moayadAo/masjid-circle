import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs what went wrong in a cubit. States are not logged: they hold
/// students' names, phones and points.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log('${bloc.runtimeType}', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}

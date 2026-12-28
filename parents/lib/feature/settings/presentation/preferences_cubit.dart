import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_parents/feature/settings/data/preferences_repository.dart';

/// A switch moves at once, and moves back when the server did not take it.
class PreferencesCubit extends RemoteCubit<Preferences> {
  PreferencesCubit(this.repository) : super(repository.read);

  final PreferencesRepository repository;

  /// One change at a time, so that an older answer never undoes a newer one.
  Future<void> _last = Future.value();

  /// Null when done, otherwise why not.
  Future<Failure?> change(RingFor kind, {required bool on}) {
    _show(kind, on: on);
    final done = _last.then((_) => repository.change(kind, on: on));
    _last = done;
    return done.then(
      (result) => result.fold((failure) {
        _show(kind, on: !on);
        return failure;
      }, (_) => null),
    );
  }

  void _show(RingFor kind, {required bool on}) {
    final now = state.data;
    if (now == null) return;
    replace({
      for (final k in RingFor.values)
        if (k == kind ? on : now.contains(k)) k,
    });
  }
}

import 'dart:async';

import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/children/data/child.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';

/// The children of whoever is signed in, for every screen.
class ChildrenCubit extends RemoteCubit<List<Child>> {
  ChildrenCubit({
    required ChildrenRepository repository,
    required GuardianSession session,
  }) : _session = session,
       super(repository.children) {
    _session.addListener(_onSession);
    _lost = repository.lost.listen((_) => load());
    _onSession();
  }

  final GuardianSession _session;
  late final StreamSubscription<int> _lost;
  int? _guardianId;

  void _onSession() {
    final id = _session.guardian?.id;
    if (id == _guardianId) return;
    _guardianId = id;
    clear();
    if (id != null) unawaited(load());
  }

  String? nameOf(int childId) =>
      state.data?.where((child) => child.id == childId).firstOrNull?.name;

  @override
  Future<void> close() async {
    _session.removeListener(_onSession);
    await _lost.cancel();
    return super.close();
  }
}

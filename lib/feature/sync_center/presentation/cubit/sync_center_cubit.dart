import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/feature/sync_center/data/sync_center_repository.dart';

@immutable
class SyncCenterState {
  const SyncCenterState({
    this.ops,
    this.studentNames = const {},
    this.busy = false,
  });

  /// Null until the queue was read.
  final List<OutboxOp>? ops;
  final Map<int, String> studentNames;

  /// An action of the teacher is being carried out.
  final bool busy;

  List<OutboxOp> get waiting => _where((s) => s.isWaiting);
  List<OutboxOp> get refused => _where((s) => s == OpState.rejected);
  List<OutboxOp> get conflicts => _where((s) => s == OpState.conflict);

  /// Newest first.
  List<OutboxOp> get done =>
      _where((s) => s == OpState.applied).reversed.toList();

  List<OutboxOp> _where(bool Function(OpState state) test) => [
    for (final op in ops ?? const <OutboxOp>[])
      if (test(op.state)) op,
  ];

  SyncCenterState copyWith({
    List<OutboxOp>? ops,
    Map<int, String>? studentNames,
    bool? busy,
  }) => SyncCenterState(
    ops: ops ?? this.ops,
    studentNames: studentNames ?? this.studentNames,
    busy: busy ?? this.busy,
  );
}

class SyncCenterCubit extends Cubit<SyncCenterState> {
  SyncCenterCubit({required this.repository}) : super(const SyncCenterState());

  final SyncCenterRepository repository;
  StreamSubscription<List<OutboxOp>>? _ops;

  Future<void> load() async {
    final names = await repository.studentNames();
    if (isClosed) return;
    emit(state.copyWith(studentNames: names));
    _ops ??= repository.watch().listen(
      (ops) => emit(state.copyWith(ops: asSaves(ops))),
    );
  }

  Future<void> syncNow() => _run(repository.syncNow);
  Future<void> retry(OutboxOp op) => _run(() => repository.retry(op));
  Future<void> discard(OutboxOp op) => _run(() => repository.discard(op));
  Future<void> keepMine(OutboxOp op) => _run(() => repository.keepMine(op));
  Future<void> keepServer(OutboxOp op) => _run(() => repository.keepServer(op));

  /// One action at a time: a second tap must not act on an op already gone.
  Future<void> _run(Future<void> Function() action) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    try {
      await action();
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }

  @override
  Future<void> close() async {
    await _ops?.cancel();
    return super.close();
  }
}

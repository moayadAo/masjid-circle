import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/network/submission_key.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';

@immutable
class PointsFormState<T> {
  const PointsFormState({
    this.points = 1,
    this.reason,
    this.note = '',
    this.saving = false,
    this.coolingDown = false,
    this.unconfirmed = false,
    this.failure,
    this.result,
  });

  final int points;
  final PointsReason? reason;
  final String note;
  final bool saving;

  /// The server asked us to wait before trying again.
  final bool coolingDown;

  /// The answer never came, so the points may be saved already. Until the
  /// server says, only the same save may be repeated: a changed one would be
  /// a second save.
  final bool unconfirmed;
  final Failure? failure;

  /// What the server stored.
  final T? result;

  bool get noteMissing => (reason?.needsNote ?? false) && note.trim().isEmpty;

  bool canSave({required int max}) =>
      !saving &&
      !coolingDown &&
      reason != null &&
      !noteMissing &&
      (unconfirmed || (points >= 1 && points <= max));

  PointsFormState<T> copyWith({
    int? points,
    PointsReason? reason,
    String? note,
    bool? saving,
    bool? coolingDown,
    bool? unconfirmed,
    Failure? Function()? failure,
    T? result,
  }) => PointsFormState(
    points: points ?? this.points,
    reason: reason ?? this.reason,
    note: note ?? this.note,
    saving: saving ?? this.saving,
    coolingDown: coolingDown ?? this.coolingDown,
    unconfirmed: unconfirmed ?? this.unconfirmed,
    failure: failure == null ? this.failure : failure(),
    result: result ?? this.result,
  );

  // ── Errors ──────────────────────────────────────────────────────────────
  // A batch names its fields `items.0.points`, a single save `points`.

  static const _fields = {'points', 'reason_code', 'note'};

  String? errorOf(String field) => failure?.fieldErrors.entries
      .where((e) => e.key.split('.').last == field)
      .firstOrNull
      ?.value;

  /// The keys of this failure that are shown under an input.
  Set<String> get visibleFields => {
    for (final key in failure?.fieldErrors.keys ?? const <String>[])
      if (_fields.contains(key.split('.').last)) key,
  };

  String? get toast => failure?.toast;
}

/// Points, a reason and a note, saved once: a reward or a deduction.
abstract class PointsFormCubit<T> extends Cubit<PointsFormState<T>> {
  PointsFormCubit({SubmissionKey? key})
    : _key = key ?? SubmissionKey(),
      super(PointsFormState<T>());

  final SubmissionKey _key;
  final _cooldown = SubmitCooldown();

  /// The most points the server allows at this moment.
  int get max;

  Future<Either<Failure, T>> send(PointsInput input, String clientUuid);

  /// The server stored it.
  void onSaved(T result) {}

  /// The server refused: what it allows has probably changed.
  void onRefused() {}

  bool get _locked => state.saving || state.unconfirmed;

  void setPoints(int points) => _edit((s) => s.copyWith(points: points));
  void setReason(PointsReason reason) =>
      _edit((s) => s.copyWith(reason: reason));
  void setNote(String note) => _edit((s) => s.copyWith(note: note));

  void _edit(PointsFormState<T> Function(PointsFormState<T>) change) {
    if (!_locked) emit(change(state).copyWith(failure: () => null));
  }

  Future<void> save() async {
    final reason = state.reason;
    if (reason == null || !state.canSave(max: max)) return;
    final note = state.note.trim();
    final input = PointsInput(
      points: state.points,
      reason: reason,
      note: note.isEmpty ? null : note,
    );
    emit(state.copyWith(saving: true, failure: () => null));
    final result = await send(input, _key.keyFor(input.toJson()));
    if (isClosed) return;
    result.fold(_failed, (saved) {
      _key.clear();
      onSaved(saved);
      emit(state.copyWith(saving: false, unconfirmed: false, result: saved));
    });
  }

  void _failed(Failure failure) {
    _key.onFailure(failure);
    _cooldown.onFailure(failure, () {
      if (!isClosed) emit(state.copyWith(coolingDown: false));
    });
    emit(
      state.copyWith(
        saving: false,
        coolingDown: _cooldown.active,
        unconfirmed:
            failure is TimeoutFailure ||
            (state.unconfirmed && failure.isUnreachable),
        failure: () => failure,
      ),
    );
    if (failure is ValidationFailure || failure is ConflictFailure) onRefused();
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

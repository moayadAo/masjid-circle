import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/exams/data/exams_repository.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid/feature/exams/presentation/cubit/exam_draft.dart';
import 'package:uuid/uuid.dart';

@immutable
class ExamFormState {
  const ExamFormState({
    required this.draft,
    this.errors = const {},
    this.saving = false,
    this.failure,
    this.outcome,
  });

  final ExamDraft draft;

  /// Messages by field name, until the field is edited.
  final Map<String, String> errors;
  final bool saving;

  /// Why the last save did not work.
  final Failure? failure;

  /// Set once it was saved or queued. The form then closes.
  final SaveOutcome? outcome;
}

/// Records an exam of either type, or corrects one.
class ExamFormCubit extends Cubit<ExamFormState> {
  factory ExamFormCubit({
    required ExamsRepository repository,
    required ExamFormArgs args,
    DateTime Function() now = DateTime.now,
    String Function()? newId,
  }) {
    final time = now();
    final today = DateTime(time.year, time.month, time.day);
    final initial = args.initial;
    return ExamFormCubit._(
      repository,
      args,
      today,
      (newId ?? const Uuid().v4)(),
      initial == null
          ? ExamDraft(type: args.type, passedAt: today)
          : ExamDraft.of(initial, today: today),
    );
  }

  ExamFormCubit._(
    this.repository,
    this.args,
    this.today,
    this._clientUuid,
    ExamDraft draft,
  ) : super(ExamFormState(draft: draft));

  final ExamsRepository repository;
  final ExamFormArgs args;
  final DateTime today;

  /// One form is one exam, however often it is sent.
  final String _clientUuid;

  /// The rating decides whether notes are needed, so its inputs clear that too.
  static const _ratingInputs = {'rating', 'score', 'max_score'};

  void edit(String field, ExamDraft Function(ExamDraft draft) change) {
    if (state.saving) return;
    emit(
      ExamFormState(
        draft: change(state.draft),
        failure: state.failure,
        errors: {
          for (final e in state.errors.entries)
            if (e.key != field &&
                !(e.key == 'notes' && _ratingInputs.contains(field)))
              e.key: e.value,
        },
      ),
    );
  }

  Future<void> save() async {
    if (state.saving || state.outcome != null) return;
    final draft = state.draft;
    final errors = draft.errors(today: today);
    if (errors.isNotEmpty) {
      return emit(ExamFormState(draft: draft, errors: errors));
    }

    final cycleId = args.initial?.cycleId ?? UserSession.cycleId;
    final circleId = args.circleId;
    // A change is about an exam that already has both.
    if (args.edits == null && (cycleId == null || circleId == null)) {
      return _fail(
        ValidationFailure(
          cycleId == null
              ? 'لا توجد دورة فعّالة حاليًا.'
              : 'الطالب غير مسجّل في أي حلقة، فلا يمكن حفظ الاختبار.',
        ),
      );
    }

    emit(ExamFormState(draft: draft, saving: true));
    final result = await _send(
      draft.toInput(
        cycleId: cycleId ?? 0,
        circleId: circleId ?? 0,
        studentId: args.studentId,
      ),
    );
    if (isClosed) return;
    result.fold(
      _fail,
      (outcome) => emit(ExamFormState(draft: draft, outcome: outcome)),
    );
  }

  Future<Either<Failure, SaveOutcome>> _send(ExamInput input) async {
    if (args.edits case final id?) {
      final result = await repository.update(id, input);
      return result.map((_) => const SaveApplied([]));
    }
    final outcome = await repository.create(
      input,
      clientUuid: _clientUuid,
      studentName: args.studentName,
      circleName: args.circleName,
      replaces: args.replaces,
    );
    return outcome is SaveRefused ? Left(outcome.failure) : Right(outcome);
  }

  void _fail(Failure failure) => emit(
    ExamFormState(
      draft: state.draft,
      failure: failure,
      errors: failure.errorsFor(state.draft.fields),
    ),
  );
}

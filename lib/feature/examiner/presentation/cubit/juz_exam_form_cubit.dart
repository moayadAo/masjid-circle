import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/network/submission_key.dart';
import 'package:masjid/core/user_session/user_session.dart';

import '../../data/models/juz_exam_input.dart';
import '../../data/models/juz_exam_model.dart';
import '../../data_source/remote/examiner_service.dart';
import 'juz_exam_form_state.dart';

class JuzExamFormCubit extends Cubit<JuzExamFormState> {
  final ExaminerService examinerService;
  final SubmissionKey _submissionKey;
  final SubmitCooldown _cooldown = SubmitCooldown();

  JuzExamFormCubit({
    required this.examinerService,
    SubmissionKey? submissionKey,
  }) : _submissionKey = submissionKey ?? SubmissionKey(),
       super(JuzExamFormInitialState());

  /// Inputs of this form. Errors about anything else go to the banner.
  static const fields = {'juz_number', 'passed_at', 'rating', 'notes'};

  int? juzNumber;
  DateTime passedAt = _todayOnly();
  JuzExamRating? rating;
  String notes = '';

  /// Messages by field name, until the field is edited.
  Map<String, String> fieldErrors = const {};

  /// Grows with every [resetForm]: an answer to an older form is ignored.
  int _form = 0;

  bool get coolingDown => _cooldown.active;

  static DateTime _todayOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void resetForm() {
    _form++;
    juzNumber = null;
    passedAt = _todayOnly();
    rating = null;
    notes = '';
    fieldErrors = const {};
    _submissionKey.clear();
    emit(JuzExamFormInitialState());
  }

  void selectJuz(int juz) {
    juzNumber = juz;
    _edited('juz_number');
    emit(JuzExamFormInitialState());
  }

  void selectDate(DateTime date) {
    passedAt = date;
    _edited('passed_at');
    emit(JuzExamFormInitialState());
  }

  void selectRating(JuzExamRating value) {
    rating = value;
    _edited('rating');
    // Whether notes are required depends on the rating.
    _edited('notes');
    emit(JuzExamFormInitialState());
  }

  void updateNotes(String value) {
    notes = value;
    if (_edited('notes')) emit(JuzExamFormInitialState());
  }

  bool get isNotesRequired => rating == JuzExamRating.failed;

  bool _edited(String field) {
    if (!fieldErrors.containsKey(field)) return false;
    fieldErrors = {...fieldErrors}..remove(field);
    return true;
  }

  void _invalid(String message, [String? field]) {
    fieldErrors = field == null ? const {} : {field: message};
    emit(JuzExamFormValidationState(errMessage: message));
  }

  Future<void> submit({required int studentId, required int? circleId}) async {
    if (state is JuzExamFormSubmittingState || coolingDown) return;

    final cycleId = UserSession.cycleId;
    if (cycleId == null) return _invalid('لا توجد دورة فعّالة حاليًا');
    if (circleId == null) {
      return _invalid('الطالب غير مسجّل في أي حلقة، فلا يمكن حفظ الاختبار');
    }
    if (juzNumber == null) {
      return _invalid('يرجى اختيار الجزء المختبر', 'juz_number');
    }
    if (rating == null) return _invalid('يرجى اختيار التقييم', 'rating');
    if (isNotesRequired && notes.trim().isEmpty) {
      return _invalid('يرجى كتابة ملاحظات التقييم', 'notes');
    }
    if (passedAt.isAfter(_todayOnly())) {
      return _invalid('لا يمكن اختيار تاريخ لاحق ليومنا', 'passed_at');
    }

    final input = JuzExamInput(
      cycleId: cycleId,
      circleId: circleId,
      studentId: studentId,
      juzNumber: juzNumber!,
      rating: rating!.value,
      passedAt:
          '${passedAt.year.toString().padLeft(4, '0')}-'
          '${passedAt.month.toString().padLeft(2, '0')}-'
          '${passedAt.day.toString().padLeft(2, '0')}',
      notes: notes.trim().isEmpty ? null : notes.trim(),
    );

    final form = _form;
    fieldErrors = const {};
    emit(JuzExamFormSubmittingState());

    final result = await examinerService.createJuzExam(
      input,
      clientUuid: _submissionKey.keyFor(input.toJson()),
    );
    if (isClosed || form != _form) return;

    result.fold(
      (failure) {
        fieldErrors = failure.fieldErrors;
        _submissionKey.onFailure(failure);
        _cooldown.onFailure(failure, () {
          if (!isClosed) emit(JuzExamFormInitialState());
        });
        emit(JuzExamFormFailureState(failure: failure));
      },
      (exam) {
        _submissionKey.clear();
        emit(JuzExamFormSuccessState(exam: exam));
      },
    );
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:uuid/uuid.dart';

import '../../data/juz_exams_repository.dart';
import '../../data/models/juz_exam_input.dart';
import '../../data/models/juz_exam_model.dart';
import 'juz_exam_form_state.dart';

class JuzExamFormCubit extends Cubit<JuzExamFormState> {
  JuzExamFormCubit({required this.repository, String Function()? newId})
    : _newId = newId ?? const Uuid().v4,
      super(JuzExamFormInitialState());

  final JuzExamsRepository repository;
  final String Function() _newId;

  /// One form is one exam, however often it is sent.
  late String _clientUuid = _newId();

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
    _clientUuid = _newId();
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

  Future<void> submit({
    required int studentId,
    required int? circleId,
    String? studentName,
    String? circleName,
  }) async {
    if (state is JuzExamFormSubmittingState) return;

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
      passedAt: isoDate(passedAt),
      notes: notes.trim().isEmpty ? null : notes.trim(),
    );

    final form = _form;
    fieldErrors = const {};
    emit(JuzExamFormSubmittingState());

    final outcome = await repository.create(
      input,
      clientUuid: _clientUuid,
      studentName: studentName,
      circleName: circleName,
    );
    if (isClosed || form != _form) return;

    if (outcome is SaveRefused) {
      fieldErrors = outcome.failure.fieldErrors;
      emit(JuzExamFormFailureState(failure: outcome.failure));
    } else {
      emit(JuzExamFormSuccessState(outcome: outcome));
    }
  }
}

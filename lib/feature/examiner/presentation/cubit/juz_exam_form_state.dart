import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/sync/save_outcome.dart';

abstract class JuzExamFormState {}

class JuzExamFormInitialState extends JuzExamFormState {}

class JuzExamFormSubmittingState extends JuzExamFormState {}

class JuzExamFormSuccessState extends JuzExamFormState {
  final SaveOutcome outcome;
  JuzExamFormSuccessState({required this.outcome});
}

class JuzExamFormFailureState extends JuzExamFormState {
  final Failure failure;
  JuzExamFormFailureState({required this.failure});
}

class JuzExamFormValidationState extends JuzExamFormState {
  final String errMessage;
  JuzExamFormValidationState({required this.errMessage});
}

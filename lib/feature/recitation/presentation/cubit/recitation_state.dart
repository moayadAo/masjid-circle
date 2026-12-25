import '../../data/student_lookup_repository.dart';

abstract class RecitationState {}

class RecitationInitial extends RecitationState {}

class RecitationLoading extends RecitationState {}

class RecitationSuccess extends RecitationState {
  final FoundStudent data;
  RecitationSuccess({required this.data});
}

class RecitationFailure extends RecitationState {
  final String errMessage;
  RecitationFailure({required this.errMessage});
}

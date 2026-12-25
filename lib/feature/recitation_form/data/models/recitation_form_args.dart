import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/shared/models/recitation_model.dart';

/// What the recitation form opens with.
class RecitationFormArgs {
  /// A new recitation.
  const RecitationFormArgs({
    required this.studentId,
    required this.studentName,
    required this.circleId,
    required this.cycleId,
    this.points,
  }) : initial = null,
       replaces = null,
       edits = null;

  /// A new recitation in place of [replaces], which the server refused.
  RecitationFormArgs.correct(
    RecitationInput this.initial, {
    required this.studentName,
    required String this.replaces,
  }) : studentId = initial.studentId,
       circleId = initial.circleId,
       cycleId = initial.cycleId,
       points = null,
       edits = null;

  /// A change to a recitation that was saved before.
  RecitationFormArgs.edit(
    RecitationInput this.initial, {
    required this.studentName,
    required RecitationRef this.edits,
  }) : studentId = initial.studentId,
       circleId = initial.circleId,
       cycleId = initial.cycleId,
       points = null,
       replaces = null;

  final int studentId;
  final String studentName;
  final int circleId;
  final int cycleId;

  /// The student's balance, when known.
  final int? points;

  /// Values to start from.
  final RecitationInput? initial;
  final String? replaces;
  final RecitationRef? edits;
}

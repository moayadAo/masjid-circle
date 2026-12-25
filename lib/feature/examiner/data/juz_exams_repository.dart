import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/feature/examiner/data/models/juz_exam_input.dart';

class JuzExamsRepository {
  JuzExamsRepository({required this.engine});

  final SyncEngine engine;

  /// Saves a new exam. Calling again with the same [clientUuid] never adds a
  /// second one. Until it is sent, it is listed in the sync centre only.
  Future<SaveOutcome> create(
    JuzExamInput input, {
    required String clientUuid,
    String? studentName,
    String? circleName,
  }) => engine.save(
    [
      NewOp(
        type: OpType.juzExamCreate,
        entityId: clientUuid,
        payload: {...input.toJson(), 'client_uuid': clientUuid},
        studentName: studentName,
        circleName: circleName,
      ),
    ],
    write: (_) async {},
    undo: (_) async {},
  );
}

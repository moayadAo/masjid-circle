import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/shared/models/pagination_model.dart';
import 'package:masjid/shared/models/recitation_model.dart';

/// The recitations of a circle or of a student.
class RecitationsCubit extends PagedListCubit<RecitationModel> {
  RecitationsCubit.circle({required this.repository, required int circleId})
    : _filter = RecitationsFilter.circle(circleId),
      super(changes: repository.changes);

  RecitationsCubit.student({required this.repository, required int studentId})
    : _filter = RecitationsFilter.student(studentId),
      super(changes: repository.changes);

  final RecitationsRepository repository;
  RecitationsFilter _filter;

  String? get fromDate => _filter.from;
  String? get toDate => _filter.to;
  bool get isFiltered => fromDate != null || toDate != null;

  Set<int> _taught = const {};

  /// A recitation is changed by whoever recorded it or by a teacher of its
  /// circle, while its cycle is open.
  bool mayChange(RecitationModel recitation) {
    final cycleId = UserSession.cycleId;
    return cycleId != null &&
        (recitation.cycleId ?? cycleId) == cycleId &&
        (recitation.teacherId == UserSession.userId ||
            _taught.contains(recitation.circleId));
  }

  Future<SaveOutcome> delete(RecitationModel recitation) =>
      repository.delete(recitation);

  @override
  Future<List<RecitationModel>?> localItems() async {
    _taught = await repository.taughtCircles();
    return repository.local(_filter);
  }

  @override
  Future<Either<Failure, PaginatedResult<RecitationModel>>> fetchPage(
    int page,
  ) => repository.page(_filter, page: page);

  @override
  Future<List<RecitationModel>> withLocalChanges(
    List<RecitationModel> server,
  ) => repository.withUnsent(server, _filter);

  Future<void> filter({String? from, String? to}) {
    final circleId = _filter.circleId;
    _filter = circleId != null
        ? RecitationsFilter.circle(circleId, from: from, to: to)
        : RecitationsFilter.student(_filter.studentId!, from: from, to: to);
    return load();
  }
}

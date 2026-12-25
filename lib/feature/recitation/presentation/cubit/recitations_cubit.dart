import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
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

  @override
  Future<List<RecitationModel>?> localItems() => repository.local(_filter);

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

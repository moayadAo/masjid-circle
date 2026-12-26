import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/paged_list_cubit.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';

/// One of the lists about a child. Only the server has them.
class RecordsCubit<T> extends PagedListCubit<T> {
  RecordsCubit(this._fetch);

  final Page<T> Function(int page) _fetch;

  @override
  Future<List<T>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<T>>> fetchPage(int page) =>
      _fetch(page);

  @override
  Future<List<T>> withLocalChanges(List<T> server) async => server;
}

/// The changes of the points, with the balance that came with them.
class PointsCubit extends RecordsCubit<PointEntry> {
  factory PointsCubit(ChildrenRepository repository, int childId) {
    late final PointsCubit cubit;
    return cubit = PointsCubit._(
      (page) => repository.points(
        childId,
        page,
        onBalance: (balance) => cubit.balance = balance,
      ),
    );
  }

  PointsCubit._(super.fetch);

  PointsBalance? balance;
}

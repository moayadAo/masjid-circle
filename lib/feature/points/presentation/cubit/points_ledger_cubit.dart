import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid/feature/points/data/remote/points_service.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// Every movement in one student's points, newest first.
class PointsLedgerCubit extends PagedListCubit<PointEntry> {
  PointsLedgerCubit({required this.service, required this.studentId});

  final PointsService service;
  final int studentId;

  LedgerFilter get filter => _filter;
  LedgerFilter _filter = const LedgerFilter();

  /// Of the rows on screen. Null until they are known.
  LedgerSummary? get summary => _summary;
  LedgerSummary? _summary;

  Future<void> filterBy(LedgerFilter filter) {
    _filter = filter;
    _summary = null;
    return load();
  }

  @override
  Future<List<PointEntry>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<PointEntry>>> fetchPage(
    int page,
  ) async {
    final asked = _filter;
    final result = await service.ledger(studentId, asked, page: page);
    return result.map((ledger) {
      // The filter may have changed while waiting.
      if (identical(asked, _filter)) _summary = ledger.summary;
      return ledger.entries;
    });
  }

  @override
  Future<List<PointEntry>> withLocalChanges(List<PointEntry> server) async =>
      server;
}

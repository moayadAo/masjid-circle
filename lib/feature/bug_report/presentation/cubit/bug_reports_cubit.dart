import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// «بلاغاتي». Only the server has it.
class BugReportsCubit extends PagedListCubit<SentBugReport> {
  BugReportsCubit({required this.repository});

  final BugReportsRepository repository;

  @override
  Future<List<SentBugReport>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<SentBugReport>>> fetchPage(int page) =>
      repository.mine(page: page);

  @override
  Future<List<SentBugReport>> withLocalChanges(
    List<SentBugReport> server,
  ) async => server;
}

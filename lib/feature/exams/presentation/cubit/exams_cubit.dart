import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/exams/data/exams_repository.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// The exams of a circle, a student or the whole mosque.
class ExamsCubit extends PagedListCubit<Exam> {
  ExamsCubit({required this.repository, required this.scope});

  final ExamsRepository repository;
  final ExamScope scope;

  ExamFilter get filter => _filter;
  ExamFilter _filter = const ExamFilter();

  Future<void> filterBy(ExamFilter filter) {
    _filter = filter;
    return load();
  }

  /// Null when it is gone.
  Future<Failure?> delete(Exam exam) async {
    final result = await repository.delete(exam.id);
    if (!isClosed) await refresh();
    return result.fold((failure) => failure, (_) => null);
  }

  @override
  Future<List<Exam>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<Exam>>> fetchPage(int page) =>
      repository.page(scope, _filter, page: page);

  @override
  Future<List<Exam>> withLocalChanges(List<Exam> server) async => server;
}

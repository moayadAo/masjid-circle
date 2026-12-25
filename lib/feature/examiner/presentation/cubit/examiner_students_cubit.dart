import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/paged_list_cubit.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/data_source/remote/examiner_service.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// All students of the mosque, for the examiner. They are on the server only.
class ExaminerStudentsCubit extends PagedListCubit<ExaminerStudentModel> {
  ExaminerStudentsCubit({
    required this.service,
    this.typingPause = const Duration(milliseconds: 350),
  });

  final ExaminerService service;

  /// How long to wait for the next letter before asking the server.
  final Duration typingPause;

  Timer? _typing;
  String _search = '';
  bool _includeInactive = false;

  bool get isSearching => _search.isNotEmpty;
  bool get includeInactive => _includeInactive;

  void search(String text) {
    _typing?.cancel();
    _typing = Timer(typingPause, () {
      final search = text.trim();
      if (isClosed || search == _search) return;
      _search = search;
      // The old names stay until the answer, so the search box keeps its place.
      unawaited(refresh(keep: false));
    });
  }

  Future<void> showInactive({required bool show}) {
    _includeInactive = show;
    return refresh(keep: false);
  }

  @override
  Future<List<ExaminerStudentModel>?> localItems() async => null;

  @override
  Future<Either<Failure, PaginatedResult<ExaminerStudentModel>>> fetchPage(
    int page,
  ) => service.getStudents(
    search: _search,
    includeInactive: _includeInactive,
    page: page,
  );

  @override
  Future<List<ExaminerStudentModel>> withLocalChanges(
    List<ExaminerStudentModel> server,
  ) async => server;

  @override
  Future<void> close() {
    _typing?.cancel();
    return super.close();
  }
}

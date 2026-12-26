import 'package:dartz/dartz.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/paged_list_cubit.dart';
import 'package:masjid_core/lists/pagination_model.dart';

class AttendanceSessionsCubit extends PagedListCubit<AttendanceSessionModel> {
  AttendanceSessionsCubit({required this.repository, required this.circleId})
    : super(changes: repository.changes);

  final AttendanceRepository repository;
  final int circleId;

  @override
  Future<List<AttendanceSessionModel>?> localItems() =>
      repository.local(circleId);

  @override
  Future<Either<Failure, PaginatedResult<AttendanceSessionModel>>> fetchPage(
    int page,
  ) => repository.page(circleId, page: page);

  @override
  Future<List<AttendanceSessionModel>> withLocalChanges(
    List<AttendanceSessionModel> server,
  ) => repository.withUnsent(server, circleId);
}

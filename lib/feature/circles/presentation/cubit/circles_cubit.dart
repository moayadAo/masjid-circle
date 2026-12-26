import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/live_list_cubit.dart';

class CirclesCubit extends LiveListCubit<CircleSummary> {
  CirclesCubit({required this.repository});

  final CirclesRepository repository;

  @override
  Stream<List<CircleSummary>?> watch() => repository.watchCircles();

  @override
  Future<Failure?> fetch() => repository.refresh();
}

class CircleStudentsCubit extends LiveListCubit<LocalStudent> {
  CircleStudentsCubit({required this.repository, required this.circleId});

  final CirclesRepository repository;
  final int circleId;

  @override
  Stream<List<LocalStudent>?> watch() => repository.watchStudents(circleId);

  @override
  Future<Failure?> fetch() => repository.refresh();
}

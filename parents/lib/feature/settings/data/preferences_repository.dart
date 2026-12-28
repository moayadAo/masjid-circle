import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_parents/core/end_point.dart';

/// What the phone may ring for. The news itself is in the app either way.
enum RingFor {
  attendance('الغياب والتأخر'),
  recitations('التسميع'),
  exams('نتائج الاختبارات'),
  points('تعديلات النقاط');

  const RingFor(this.label);
  final String label;
}

/// The kinds that ring.
typedef Preferences = Set<RingFor>;

class PreferencesRepository {
  PreferencesRepository({required this.api});

  final ApiConsumer api;

  Future<Either<Failure, Preferences>> read() =>
      _try(() => api.get(EndPoint.preferences));

  Future<Either<Failure, Preferences>> change(
    RingFor kind, {
    required bool on,
  }) => _try(() => api.put(EndPoint.preferences, data: {kind.name: on}));

  Future<Either<Failure, Preferences>> _try(
    Future<dynamic> Function() ask,
  ) async {
    try {
      final data = ((await ask()) as Map)['data'] as Map;
      return Right({
        for (final kind in RingFor.values)
          if (data[kind.name] == true) kind,
      });
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

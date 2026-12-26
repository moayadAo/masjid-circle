// daily_report_service.dart

import 'package:dartz/dartz.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/daily_report/data/model/daily_report_model.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

abstract class DailyReportService {
  /// GET /api/mobile/v1/recitations/daily-report
  /// [date] format: YYYY-MM-DD, defaults to today on the server if omitted.
  Future<Either<Failure, List<DailyReportStudentModel>>> getDailyReport({
    required int circleId,
    String? date,
  });
}

class DailyReportServiceImpl implements DailyReportService {
  final ApiConsumer apiConsumer;

  DailyReportServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, List<DailyReportStudentModel>>> getDailyReport({
    required int circleId,
    String? date,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.dailyReport,
        queryParameter: {
          'circle_id': circleId,
          if (date != null && date.isNotEmpty) 'date': date,
        },
      );

      final data = response['data'] as List<dynamic>? ?? [];
      final students = data
          .map(
            (e) => DailyReportStudentModel.fromJson(e as Map<String, dynamic>),
          )
          .toList();

      students.sort((a, b) => a.studentName.compareTo(b.studentName));

      return Right(students);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

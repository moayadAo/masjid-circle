import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/data/model/report_period.dart';

/// The same numbers as the dashboard's reports. Nothing is counted here.
class CircleReportsService {
  const CircleReportsService({required this.api});

  final ApiConsumer api;

  Future<Either<Failure, CircleReport>> circle(
    int circleId,
    ReportPeriod period,
  ) => _get(EndPoint.circleSummary(circleId), period, CircleReport.fromJson);

  Future<Either<Failure, StudentReport>> student(
    int circleId,
    int studentId,
    ReportPeriod period,
  ) => _get(
    EndPoint.circleStudentSummary(circleId, studentId),
    period,
    StudentReport.fromJson,
  );

  Future<Either<Failure, T>> _get<T>(
    String address,
    ReportPeriod period,
    T Function(Json json) read,
  ) async {
    try {
      final response =
          await api.get(address, queryParameter: period.toQuery()) as Json;
      return Right(read(response['data'] as Json));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

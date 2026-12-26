import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/pagination_model.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/period/report_period.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/feature/children/data/child.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/data/child_summary.dart';

typedef Page<T> = Future<Either<Failure, PaginatedResult<T>>>;

/// The children of the account and what the mosque recorded about them.
class ChildrenRepository {
  ChildrenRepository({required this.api});

  final ApiConsumer api;

  final _lost = StreamController<int>.broadcast();

  /// Children the server no longer shows to this account.
  Stream<int> get lost => _lost.stream;

  Future<void> dispose() => _lost.close();

  Future<Either<Failure, List<Child>>> children() => _try(() async {
    final response = await api.get(EndPoint.children);
    return Child.listFrom(response['data']);
  });

  Future<Either<Failure, ChildSummary>> summary(int id, ReportPeriod period) =>
      _ofChild(id, () async {
        final response = await api.get(
          EndPoint.summary(id),
          queryParameter: period.toQuery(),
        );
        return ChildSummary.fromJson(
          (response['data'] as Map)['report'] as Map<String, dynamic>,
        );
      });

  Page<Attendance> attendance(int id, int page) =>
      _page(id, EndPoint.attendance(id), page, Attendance.fromJson);

  Page<Recitation> recitations(int id, int page) =>
      _page(id, EndPoint.recitations(id), page, Recitation.fromJson);

  Page<Exam> exams(int id, int page) =>
      _page(id, EndPoint.exams(id), page, Exam.fromJson);

  /// [onBalance] gets the balance that comes with the page.
  Page<PointEntry> points(
    int id,
    int page, {
    required void Function(PointsBalance balance) onBalance,
  }) => _page(
    id,
    EndPoint.points(id),
    page,
    PointEntry.fromJson,
    onMeta: (meta) {
      final summary = meta['summary'];
      if (summary is Map<String, dynamic>) {
        onBalance(PointsBalance.fromJson(summary));
      }
    },
  );

  Page<T> _page<T>(
    int id,
    String path,
    int page,
    T Function(Map<String, dynamic>) read, {
    void Function(Map<String, dynamic> meta)? onMeta,
  }) => _ofChild(id, () async {
    final response =
        await api.get(path, queryParameter: {'page': page, 'per_page': 20})
            as Map<String, dynamic>;
    final result = PaginatedResult(
      items: [
        for (final row in response['data'] as List)
          read(row as Map<String, dynamic>),
      ],
      meta: PaginationMeta.of(response),
    );
    final meta = response['meta'];
    if (meta is Map<String, dynamic>) onMeta?.call(meta);
    return result;
  });

  Future<Either<Failure, T>> _ofChild<T>(
    int id,
    Future<T> Function() request,
  ) async {
    final result = await _try(request);
    result.leftMap((failure) {
      if (failure is NotFoundFailure && !_lost.isClosed) _lost.add(id);
    });
    return result;
  }

  Future<Either<Failure, T>> _try<T>(Future<T> Function() request) async {
    try {
      return Right(await request());
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

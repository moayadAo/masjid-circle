import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/local_db/local_store.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/bug_report/data/model/bug_report_draft.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';
import 'package:masjid/shared/models/pagination_model.dart';

/// The user's problem reports, and the one they are still writing.
///
/// The draft is in the user's own database, so it goes when they sign out.
class BugReportsRepository {
  BugReportsRepository({required this.api, required this.store});

  static const _draftKey = 'bug_report';

  final ApiConsumer api;
  final LocalStore store;

  Future<SentBugReport?>? _sendingWaiting;

  // ── The draft ───────────────────────────────────────────────────────────

  Future<BugReportDraft?> draft() async =>
      _read(await store.db?.readDraft(_draftKey));

  Stream<BugReportDraft?> watchDraft() =>
      store.db?.watchDraft(_draftKey).map(_read) ?? Stream.value(null);

  /// An empty draft is removed.
  Future<void> keep(BugReportDraft draft) async {
    if (draft.isEmpty) return discardDraft();
    await store.db?.writeDraft(
      _draftKey,
      draft.toJson(),
      image: draft.screenshot?.bytes,
    );
  }

  Future<void> discardDraft() async => store.db?.deleteDraft(_draftKey);

  static BugReportDraft? _read(Draft? row) =>
      row == null ? null : BugReportDraft.fromJson(row.data, row.image);

  // ── The server ──────────────────────────────────────────────────────────

  Future<Either<Failure, SentBugReport>> send(BugReportDraft report) async {
    final db = store.db;
    try {
      final sent = await _post(report);
      // The user may have signed out, or begun another report, meanwhile.
      if (identical(store.db, db) && (await draft())?.key == report.key) {
        await db?.deleteDraft(_draftKey);
      }
      return Right(sent);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  Future<SentBugReport> _post(
    BugReportDraft report, {
    bool withCircle = true,
  }) async {
    final screenshot = report.screenshot;
    final steps = report.steps.trim();
    final context = report.context.toJson();
    if (!withCircle) context.remove('circle_id');
    try {
      final response = await api.post(
        EndPoint.bugReports,
        isFormData: true,
        idempotencyKey: report.key,
        data: {
          ...context,
          'description': report.description.trim(),
          if (steps.isNotEmpty) 'steps': steps,
          if (screenshot != null)
            'screenshot': UploadFile(
              bytes: screenshot.bytes,
              name: screenshot.fileName,
              mimeType: screenshot.mimeType,
            ),
        },
      );
      return SentBugReport.fromJson(response['data'] as Map<String, dynamic>);
    } on Failure catch (failure) {
      // The user did not choose the circle, so they could not correct it.
      if (withCircle && failure.errorCode == 'bug_report_circle_invalid') {
        return _post(report, withCircle: false);
      }
      rethrow;
    }
  }

  /// Sends the report that waits for a connection, if there is one.
  Future<SentBugReport?> sendWaiting() => _sendingWaiting ??= _sendWaiting()
      .whenComplete(() => _sendingWaiting = null);

  Future<SentBugReport?> _sendWaiting() async {
    final waiting = await draft();
    if (waiting == null || !waiting.isWaiting) return null;
    final result = await send(waiting);
    return result.fold((failure) async {
      final isRefused =
          failure is ValidationFailure ||
          failure is ConflictFailure ||
          failure is ForbiddenFailure;
      // Sending it again would not help. It stays as a draft to correct.
      if (isRefused && (await draft())?.key == waiting.key) {
        await keep(waiting.waiting(waiting: false));
      }
      return null;
    }, (sent) => sent);
  }

  /// The user's own reports, newest first.
  Future<Either<Failure, PaginatedResult<SentBugReport>>> mine({
    required int page,
  }) async {
    try {
      final response =
          await api.get(
                EndPoint.bugReports,
                queryParameter: {'page': page, 'per_page': 20},
              )
              as Map<String, dynamic>;
      return Right(
        PaginatedResult(
          items: [
            for (final row in response['data'] as List)
              SentBugReport.fromJson(row as Map<String, dynamic>),
          ],
          meta: PaginationMeta.of(response),
        ),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}

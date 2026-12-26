import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/form_failure.dart';

final _request = RequestOptions(path: '/x');

Failure _network(DioExceptionType type) =>
    Failure.from(DioException(requestOptions: _request, type: type));

Failure _answer(
  int status,
  Object? body, {
  Map<String, List<String>>? headers,
}) => Failure.from(
  DioException(
    requestOptions: _request,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: _request,
      statusCode: status,
      data: body,
      headers: Headers.fromMap(headers ?? {}),
    ),
  ),
);

void main() {
  test('maps network problems', () {
    expect(_network(DioExceptionType.connectionError), isA<OfflineFailure>());
    expect(_network(DioExceptionType.unknown), isA<OfflineFailure>());
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      expect(_network(type), isA<TimeoutFailure>());
    }
  });

  test('maps every status to its own failure', () {
    const body = {'message': 'رسالة', 'error_code': 'some_code', 'data': null};
    expect(_answer(401, body), isA<SessionExpiredFailure>());
    expect(_answer(403, body), isA<ForbiddenFailure>());
    expect(_answer(404, body), isA<NotFoundFailure>());
    expect(_answer(409, body), isA<ConflictFailure>());
    expect(_answer(422, body), isA<ValidationFailure>());
    expect(_answer(429, body), isA<RateLimitedFailure>());
    expect(_answer(500, body), isA<ServerFailure>());
    expect(_answer(503, body), isA<ServerFailure>());
    expect(_answer(400, body), isA<ConflictFailure>());
    expect(_answer(403, body).message, 'رسالة');
    expect(_answer(403, body).errorCode, 'some_code');
  });

  test('never shows technical text of a server crash', () {
    final failure = _answer(500, {'message': 'SQLSTATE[HY000] ...'});
    expect(failure.message, isNot(contains('SQLSTATE')));
    expect(_answer(502, '<html>Bad gateway</html>'), isA<ServerFailure>());
  });

  test('422 keeps the first message of each field', () {
    final failure = _answer(422, {
      'message': 'بيانات غير صحيحة',
      'data': {
        'from_page': ['مسجلة مسبقًا', 'أخرى'],
        'rating': 'مطلوب',
      },
      'error_code': 'overlapping_page_range',
    });
    expect(failure.fieldErrors, {
      'from_page': 'مسجلة مسبقًا',
      'rating': 'مطلوب',
    });
    expect(failure.errorCode, 'overlapping_page_range');
  });

  test('422 without fields does not break', () {
    for (final data in [null, [], 'x']) {
      expect(_answer(422, {'message': 'م', 'data': data}).fieldErrors, isEmpty);
    }
  });

  test('429 reads the wait from the body, then from the header', () {
    final fromBody = _answer(429, {
      'data': {'retry_after': 42},
    });
    expect((fromBody as RateLimitedFailure).retryAfter, 42);
    expect(fromBody.message, contains('42 ثانية'));
    expect(RateLimitedFailure(null, 3600).message, contains('60 دقيقة'));

    final fromHeader = _answer(
      429,
      null,
      headers: {
        'retry-after': ['7'],
      },
    );
    expect((fromHeader as RateLimitedFailure).retryAfter, 7);
    expect((_answer(429, null) as RateLimitedFailure).retryAfter, isNull);
  });

  test('an unreadable reply is a server failure, not a crash', () {
    expect(Failure.from(TypeError()), isA<ServerFailure>());
    const original = OfflineFailure();
    expect(Failure.from(original), same(original));
  });

  group('where a form shows a failure', () {
    const fields = {'from_page', 'rating'};

    test('visible fields go next to the input only', () {
      const failure = ValidationFailure('عام', {
        'from_page': ['خطأ'],
      });
      expect(failure.errorsFor(fields), {'from_page': 'خطأ'});
      expect(failure.bannerFor(fields), isNull);
      expect(failure.toast, isNull);
    });

    test('hidden fields and general errors go to the banner', () {
      const hidden = ValidationFailure('عام', {
        'student_id': ['طالب غير نشط'],
      });
      expect(hidden.bannerFor(fields), 'طالب غير نشط');
      expect(const ConflictFailure('مغلقة').bannerFor(fields), 'مغلقة');
    });

    test('network failures offer a retry, the others do not', () {
      expect(const OfflineFailure().canRetry, isTrue);
      expect(const TimeoutFailure().canRetry, isTrue);
      expect(const OfflineFailure().bannerFor(fields), isNotNull);
      expect(const ServerFailure().canRetry, isFalse);
      expect(const ForbiddenFailure('ممنوع').toast, 'ممنوع');
    });
  });
}

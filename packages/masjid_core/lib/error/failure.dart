import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// Every way a request can fail, as the screens need to tell them apart.
///
/// [message] is Arabic and ready to show. Logic must look at the type or at
/// [errorCode], never at the text.
sealed class Failure implements Exception {
  const Failure(this.message, {this.errorCode});

  final String message;
  final String? errorCode;

  /// The server did not hear us, or we did not hear it.
  bool get isUnreachable => this is OfflineFailure || this is TimeoutFailure;

  /// Turns anything caught around an API call into a [Failure].
  factory Failure.from(Object error, [StackTrace? stackTrace]) {
    if (error is Failure) return error;
    if (error is DioException) return _fromDio(error);

    // A reply we could not read (missing field, wrong type) lands here.
    log('Unexpected error', error: error, stackTrace: stackTrace);
    return const ServerFailure(null, 'unreadable_answer');
  }

  static Failure _fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutFailure();
      case DioExceptionType.badResponse:
        break;
      default:
        if (e.response == null) return const OfflineFailure();
    }

    final body = e.response?.data;
    final json = body is Map ? body : const {};
    final message = _text(json['message']);
    final code = _text(json['error_code']);
    final data = json['data'];
    final status = e.response?.statusCode ?? 0;

    switch (status) {
      case 401:
        return SessionExpiredFailure(message, code);
      case 403:
        return ForbiddenFailure(message, code);
      case 404:
        return NotFoundFailure(message, code);
      case 422:
        return ValidationFailure(message, _fields(data), code);
      case 429:
        return RateLimitedFailure(message, _retryAfter(e.response, data), code);
      // 400 is how the server answers business rules to old app versions.
      case 400:
      case 409:
        return ConflictFailure(
          message,
          errorCode: code,
          fields: _fields(data),
          data: data is Map ? Map<String, dynamic>.from(data) : null,
        );
      default:
        return ServerFailure(status < 500 ? message : null, code);
    }
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static Map<String, List<String>> _fields(Object? data) {
    if (data is! Map) return const {};
    final fields = <String, List<String>>{};
    data.forEach((key, value) {
      final messages = value is List
          ? value.whereType<String>().toList()
          : [if (value is String) value];
      if (messages.isNotEmpty) fields['$key'] = messages;
    });
    return fields;
  }

  static int? _retryAfter(Response? response, Object? data) {
    final fromBody = data is Map ? data['retry_after'] : null;
    if (fromBody is num) return fromBody.toInt();
    return int.tryParse(response?.headers.value('retry-after') ?? '');
  }

  /// First message per field, for showing next to the inputs.
  Map<String, String> get fieldErrors => const {};

  @override
  String toString() => message;
}

/// The request never reached the server.
class OfflineFailure extends Failure {
  const OfflineFailure() : super('لا يوجد اتصال بالإنترنت');
}

/// No answer in time: the server may or may not have done the work.
class TimeoutFailure extends Failure {
  const TimeoutFailure() : super('انتهت مهلة الاتصال، تحقق من الإنترنت');
}

class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure([String? message, String? errorCode])
    : super(
        message ?? 'انتهت الجلسة. سجّل الدخول مرة أخرى.',
        errorCode: errorCode,
      );
}

/// 403: the session is fine, this action is not allowed.
class ForbiddenFailure extends Failure {
  const ForbiddenFailure([String? message, String? errorCode])
    : super(
        message ?? 'ليس لديك صلاحية لتنفيذ هذا الإجراء',
        errorCode: errorCode,
      );

  /// The whole account may not use the app, not just this action.
  bool get blocksApp =>
      errorCode == 'mobile_access_denied' || errorCode == 'guardian_disabled';
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([String? message, String? errorCode])
    : super(message ?? 'لم يتم العثور على المطلوب', errorCode: errorCode);
}

class ValidationFailure extends Failure {
  const ValidationFailure([
    String? message,
    this.fields = const {},
    String? errorCode,
  ]) : super(message ?? 'بعض البيانات غير صحيحة', errorCode: errorCode);

  final Map<String, List<String>> fields;

  @override
  Map<String, String> get fieldErrors =>
      fields.map((key, messages) => MapEntry(key, messages.first));
}

class ConflictFailure extends Failure {
  const ConflictFailure(
    String? message, {
    super.errorCode,
    this.fields = const {},
    this.data,
  }) : super(message ?? 'تعذّر تنفيذ العملية بسبب تعارض في البيانات');

  final Map<String, List<String>> fields;
  final Map<String, dynamic>? data;

  @override
  Map<String, String> get fieldErrors =>
      fields.map((key, messages) => MapEntry(key, messages.first));
}

class RateLimitedFailure extends Failure {
  RateLimitedFailure([String? message, this.retryAfter, String? errorCode])
    : super(
        retryAfter != null
            ? 'محاولات كثيرة. انتظر ${_wait(retryAfter)} ثم أعد المحاولة.'
            : message ?? 'محاولات كثيرة. انتظر قليلًا ثم أعد المحاولة.',
        errorCode: errorCode,
      );

  final int? retryAfter;

  /// Nobody counts 3600 seconds.
  static String _wait(int seconds) => seconds < 120
      ? '$seconds ثانية'
      : arabicCount(
          (seconds / 60).ceil(),
          one: 'دقيقة',
          two: 'دقيقتين',
          few: 'دقائق',
          many: 'دقيقة',
        );
}

class ServerFailure extends Failure {
  const ServerFailure([String? message, String? errorCode])
    : super(
        message ?? 'حدث خطأ غير متوقع، يرجى المحاولة لاحقًا',
        errorCode: errorCode,
      );
}

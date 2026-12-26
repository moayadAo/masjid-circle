import 'package:dio/dio.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_key.dart';
import 'package:masjid_core/network/api/api_session.dart';
import 'package:masjid_core/network/session_events.dart';

/// Told about every request that failed.
typedef FailureListener =
    void Function(String path, Failure failure, {int? status});

class ApiInterceptors extends Interceptor {
  ApiInterceptors({
    required this.events,
    required this.session,
    this.onFailure,
    this.quietPaths = const {},
    this.headers = const {},
  });

  final SessionEvents events;
  final ApiSession session;
  final FailureListener? onFailure;

  /// Requests whose caller reacts to a 403 itself. An event would make the one
  /// that asks for the user's rights ask forever.
  final Set<String> quietPaths;

  /// Sent with every request, beside the usual ones.
  final Map<String, String> headers;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = session.token;
    if (token != null) {
      options.headers[ApiKey.authorization] = _bearer(token);
    }

    options.headers.addAll(headers);
    options.headers[ApiKey.accept] = ApiValue.json;
    options.headers[ApiKey.appVersion] = AppInfo.version;
    options.headers[ApiKey.platform] = AppInfo.platform;

    if (options.data is! FormData) {
      options.headers[ApiKey.contentType] = ApiValue.json;
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final failure = Failure.from(err);
    onFailure?.call(
      err.requestOptions.path,
      failure,
      status: err.response?.statusCode,
    );

    if (failure is SessionExpiredFailure) {
      // A late answer to a previous session must not end the new one.
      final sentWith = err.requestOptions.headers[ApiKey.authorization];
      final token = session.token;
      if (token != null && sentWith == _bearer(token)) {
        await session.end();
        events.add(SessionExpired());
      }
    } else if (failure is ForbiddenFailure &&
        session.token != null &&
        !quietPaths.contains(err.requestOptions.path)) {
      events.add(AccessDenied(failure));
    }

    handler.next(err);
  }

  static String _bearer(String token) => '${ApiValue.bearer}$token';
}

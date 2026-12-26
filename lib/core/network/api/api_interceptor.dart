import 'package:dio/dio.dart';
import 'package:masjid/core/app_info/app_info.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_key.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/user_session/user_session.dart';

class ApiInterceptors extends Interceptor {
  ApiInterceptors({required this.events, this.diagnostics});

  final SessionEvents events;
  final Diagnostics? diagnostics;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = UserSession.token;
    if (token != null) {
      options.headers[ApiKey.authorization] = _bearer(token);
    }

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
    diagnostics?.onFailure(
      err.requestOptions.path,
      failure,
      status: err.response?.statusCode,
    );

    if (failure is SessionExpiredFailure) {
      // A late answer to a previous session must not end the new one.
      final sentWith = err.requestOptions.headers[ApiKey.authorization];
      final token = UserSession.token;
      if (token != null && sentWith == _bearer(token)) {
        await UserSession.clear();
        events.add(SessionExpired());
      }
    } else if (failure is ForbiddenFailure &&
        UserSession.isSignedIn &&
        // Its caller reacts itself; an event would make it ask forever.
        err.requestOptions.path != EndPoint.me) {
      events.add(AccessDenied(failure));
    }

    handler.next(err);
  }

  static String _bearer(String token) => '${ApiValue.bearer}$token';
}

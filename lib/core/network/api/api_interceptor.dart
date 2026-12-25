import 'package:dio/dio.dart';
import 'package:masjid/core/app_info/app_info.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_key.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/user_session/user_session.dart';

class ApiInterceptors extends Interceptor {
  ApiInterceptors({required this.events});

  final SessionEvents events;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = UserSession.token;
    if (token != null) {
      options.headers[ApiKey.AUTHORIZATION] = _bearer(token);
    }

    options.headers[ApiKey.ACCEPT] = ApiValue.acceptValue;
    options.headers[ApiKey.APP_VERSION] = AppInfo.version;
    options.headers[ApiKey.PLATFORM] = AppInfo.platform;

    if (options.data is! FormData) {
      options.headers[ApiKey.CONTENTTYPE] = ApiValue.contentTypeValue;
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final failure = Failure.from(err);

    if (failure is SessionExpiredFailure) {
      // A late answer to a previous session must not end the new one.
      final sentWith = err.requestOptions.headers[ApiKey.AUTHORIZATION];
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

  static String _bearer(String token) => '${ApiValue.authorizationValue}$token';
}

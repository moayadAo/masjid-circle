import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:masjid_core/env/app_env.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/network/api/api_interceptor.dart';
import 'package:masjid_core/network/api/api_key.dart';
import 'package:masjid_core/network/api/api_session.dart';
import 'package:masjid_core/network/session_events.dart';

class DioConsumer extends ApiConsumer {
  DioConsumer({
    required this.dio,
    required SessionEvents events,
    required ApiSession session,
    FailureListener? onFailure,
    Set<String> quietPaths = const {},
    Map<String, String> headers = const {},
    this.inProgressDelay = const Duration(seconds: 2),
    bool logRequests = kDebugMode,
  }) {
    dio.options.baseUrl = AppEnv.apiBaseUrl;
    dio.options.connectTimeout = const Duration(seconds: 10);
    dio.options.sendTimeout = const Duration(seconds: 30);
    dio.options.receiveTimeout = const Duration(seconds: 30);

    dio.interceptors.add(
      ApiInterceptors(
        events: events,
        session: session,
        onFailure: onFailure,
        quietPaths: quietPaths,
        headers: headers,
      ),
    );

    // Never in a released app: bodies hold passwords and students' data.
    if (kDebugMode && logRequests) {
      dio.interceptors.add(
        LogInterceptor(
          logPrint: (object) => debugPrint('$object'),
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: true,
        ),
      );
    }
  }

  static const _maxInProgressRetries = 3;

  final Dio dio;

  /// Wait before asking again about a save the server is still working on.
  final Duration inProgressDelay;

  @override
  Future delete(
    final String path, {
    final dynamic data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  }) => _send(
    () => dio.delete(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameter,
    ),
  );

  @override
  Future get(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
  }) => _send(() => dio.get(path, data: data, queryParameters: queryParameter));

  @override
  Future<({dynamic data, String? etag})?> getIfChanged(
    final String path, {
    final String? etag,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        path,
        options: Options(
          headers: {'If-None-Match': ?etag},
          validateStatus: (status) =>
              status != null && (status == 304 || status ~/ 100 == 2),
        ),
      );
      if (response.statusCode == 304) return null;
      return (data: response.data, etag: response.headers.value('etag'));
    } on DioException catch (e, stackTrace) {
      throw Failure.from(e, stackTrace);
    }
  }

  @override
  Future patch(
    final String path, {
    final dynamic data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  }) => _send(
    () => dio.patch(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameter,
    ),
  );

  @override
  Future put(
    final String path, {
    final dynamic data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  }) => _send(
    () => dio.put(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameter,
    ),
  );

  @override
  Future post(
    final String path, {
    final dynamic data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
    final ProgressCallback? onSendProgress,
    final String? idempotencyKey,
  }) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _send(
          () => dio.post(
            path,
            data: _body(data, isFormData),
            queryParameters: queryParameter,
            onSendProgress: onSendProgress,
            options: idempotencyKey == null
                ? null
                : Options(headers: {ApiKey.idempotencyKey: idempotencyKey}),
          ),
        );
      } on ConflictFailure catch (failure) {
        final stillRunning = failure.errorCode == 'request_in_progress';
        if (!stillRunning || attempt >= _maxInProgressRetries) rethrow;
        await Future<void>.delayed(inProgressDelay);
      }
    }
  }

  /// Built again for every attempt: a form can be sent only once.
  static Object? _body(dynamic data, bool isFormData) {
    if (!isFormData || data is! Map<String, dynamic>) return data;
    return FormData.fromMap({
      for (final MapEntry(:key, :value) in data.entries)
        key: value is UploadFile
            ? MultipartFile.fromBytes(
                value.bytes,
                filename: value.name,
                contentType: DioMediaType.parse(value.mimeType),
              )
            : value,
    });
  }

  static Future<dynamic> _send(Future<Response> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (e, stackTrace) {
      throw Failure.from(e, stackTrace);
    }
  }
}

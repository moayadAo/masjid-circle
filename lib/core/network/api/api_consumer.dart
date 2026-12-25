import 'package:dio/dio.dart';
import 'package:masjid/core/error/failure.dart';

/// Every method throws a [Failure] when the request does not succeed.
abstract class ApiConsumer {
  Future<dynamic> get(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
  });

  /// Null when the server's copy still is the one with this [etag].
  Future<({dynamic data, String? etag})?> getIfChanged(
    final String path, {
    final String? etag,
  });
  Future<dynamic> post(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
    final ProgressCallback? onSendProgress,

    /// Repeating a save with the same key never saves twice.
    final String? idempotencyKey,
  });
  Future<dynamic> delete(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  });
  Future<dynamic> patch(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  });
  Future<dynamic> put(
    final String path, {
    final Object? data,
    final Map<String, dynamic>? queryParameter,
    final bool isFormData = false,
  });
}

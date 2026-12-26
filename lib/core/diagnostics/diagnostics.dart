import 'package:flutter/foundation.dart';
import 'package:masjid/core/app_info/app_info.dart';
import 'package:masjid/core/diagnostics/device_details.dart';
import 'package:masjid/core/error/failure.dart';

/// Remembers where the user is and what failed last, for a bug report.
///
/// Only addresses and codes: never a name, a phone or the text of an answer.
class Diagnostics {
  Diagnostics({this.readDevice = DeviceDetails.read});

  final Future<DeviceDetails> Function() readDevice;

  String _screen = '/';
  int? _circleId;
  String? _errorCode;
  String? _requestPath;

  /// [pattern] is the route as it is declared, `/my-circles/:circleId`.
  void onScreen(String pattern, Map<String, String> parameters) {
    _screen = pattern;
    _circleId = int.tryParse(parameters['circleId'] ?? '');
  }

  void onFailure(String path, Failure failure, {int? status}) {
    _requestPath = path.split('?').first;
    _errorCode =
        failure.errorCode ??
        switch (failure) {
          OfflineFailure() => 'offline',
          TimeoutFailure() => 'timeout',
          _ => 'http_$status',
        };
  }

  /// [errorCode] is the error the user is reporting, when it is known.
  Future<ProblemContext> snapshot({String? errorCode}) async {
    final screen = _screen;
    final circleId = _circleId;
    final code = errorCode ?? _errorCode;
    final path = _requestPath;
    final device = await readDevice();
    return ProblemContext(
      screen: screen,
      appVersion: AppInfo.release,
      buildNumber: AppInfo.build,
      platform: AppInfo.platform,
      osVersion: device.osVersion,
      deviceModel: device.model,
      errorCode: code,
      requestPath: path,
      circleId: circleId,
    );
  }
}

/// What was going on when the user met a problem.
@immutable
class ProblemContext {
  const ProblemContext({
    required this.screen,
    required this.appVersion,
    required this.platform,
    this.buildNumber,
    this.osVersion,
    this.deviceModel,
    this.errorCode,
    this.requestPath,
    this.circleId,
  });

  factory ProblemContext.fromJson(Map<String, dynamic> json) => ProblemContext(
    screen: json['screen'] as String,
    appVersion: json['app_version'] as String,
    platform: json['platform'] as String,
    buildNumber: json['build_number'] as String?,
    osVersion: json['os_version'] as String?,
    deviceModel: json['device_model'] as String?,
    errorCode: json['last_error_code'] as String?,
    requestPath: json['last_request_path'] as String?,
    circleId: json['circle_id'] as int?,
  );

  final String screen;
  final String appVersion;
  final String platform;
  final String? buildNumber;
  final String? osVersion;
  final String? deviceModel;
  final String? errorCode;
  final String? requestPath;
  final int? circleId;

  Map<String, dynamic> toJson() => {
    'screen': screen,
    'app_version': appVersion,
    'platform': platform,
    'build_number': ?buildNumber,
    'os_version': ?osVersion,
    'device_model': ?deviceModel,
    'last_error_code': ?errorCode,
    'last_request_path': ?requestPath,
    'circle_id': ?circleId,
  };
}

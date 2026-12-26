import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// The phone, as a developer needs it to repeat a problem.
@immutable
class DeviceDetails {
  const DeviceDetails({this.osVersion, this.model});

  final String? osVersion;
  final String? model;

  /// Unknown details are left out: a report without them is still worth
  /// sending.
  static Future<DeviceDetails> read() async {
    try {
      return switch (await DeviceInfoPlugin().deviceInfo) {
        final AndroidDeviceInfo info => DeviceDetails(
          osVersion:
              'Android ${info.version.release} (SDK ${info.version.sdkInt})',
          model: '${info.manufacturer} ${info.model}',
        ),
        final IosDeviceInfo info => DeviceDetails(
          osVersion: '${info.systemName} ${info.systemVersion}',
          model: info.modelName,
        ),
        _ => const DeviceDetails(),
      };
    } catch (_) {
      return const DeviceDetails();
    }
  }
}

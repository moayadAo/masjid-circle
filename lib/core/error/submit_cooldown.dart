import 'dart:async';

import 'package:masjid/core/error/failure.dart';

/// Keeps a save button off for as long as the server asked us to wait.
class SubmitCooldown {
  static const _defaultSeconds = 10;

  Timer? _timer;

  bool get active => _timer?.isActive ?? false;

  /// Starts only for "too many requests"; other failures can retry at once.
  void onFailure(Failure failure, void Function() onEnd) {
    if (failure is! RateLimitedFailure) return;
    _timer?.cancel();
    _timer = Timer(
      Duration(seconds: failure.retryAfter ?? _defaultSeconds),
      onEnd,
    );
  }

  void cancel() => _timer?.cancel();
}

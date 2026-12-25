import 'package:masjid/core/error/failure.dart';

/// Decides where a failed save is shown in a form.
extension FormFailure on Failure {
  /// Errors for the inputs the form actually has on screen.
  Map<String, String> errorsFor(Set<String> visibleFields) => {
    for (final e in fieldErrors.entries)
      if (visibleFields.contains(e.key)) e.key: e.value,
  };

  /// Text for the banner at the top of the form, or null when the message is
  /// shown elsewhere (next to an input, as a toast, or on the login screen).
  String? bannerFor(Set<String> visibleFields) {
    switch (this) {
      case OfflineFailure():
        return 'لا يوجد اتصال. بياناتك محفوظة في النموذج.';
      case TimeoutFailure():
        return 'لم يتم التأكد من الحفظ. أعد المحاولة وسيُمنع التكرار تلقائيًا.';
      case ValidationFailure() || ConflictFailure():
        final hidden = fieldErrors.entries
            .where((e) => !visibleFields.contains(e.key))
            .map((e) => e.value);
        if (hidden.isNotEmpty) return hidden.toSet().join('\n');
        return fieldErrors.isEmpty ? message : null;
      case SessionExpiredFailure() ||
          ForbiddenFailure() ||
          NotFoundFailure() ||
          RateLimitedFailure() ||
          ServerFailure():
        return null;
    }
  }

  /// Text for a toast, or null when a banner or a field already shows it.
  String? get toast => switch (this) {
    ForbiddenFailure() ||
    NotFoundFailure() ||
    RateLimitedFailure() ||
    ServerFailure() => message,
    _ => null,
  };

  /// Whether sending the same data again can succeed.
  bool get canRetry => this is OfflineFailure || this is TimeoutFailure;
}

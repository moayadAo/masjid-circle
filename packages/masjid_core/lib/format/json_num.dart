/// A whole number from the server: `12`, `12.0`, or [fallback] for none.
int asInt(Object? value, {int fallback = 0}) =>
    value is num ? value.toInt() : fallback;

int? asIntOrNull(Object? value) => value is num ? value.toInt() : null;

/// `7` for 7.0, and `7.5` as it is.
String plainNumber(num value) =>
    value == value.truncate() ? '${value.truncate()}' : '$value';

/// A number as people type it, with Arabic digits and separators too.
/// Null when it is none.
num? parseTypedNumber(String text) {
  final digits = text.trim().replaceAllMapped(
    RegExp('[٠-٩٫,]'),
    (match) => switch (match[0]!) {
      '٫' || ',' => '.',
      final digit => '${digit.codeUnitAt(0) - 0x660}',
    },
  );
  final number = num.tryParse(digits);
  return number != null && number.isFinite ? number : null;
}

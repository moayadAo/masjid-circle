import 'package:masjid_parents/shared/latin_digits.dart';

/// The code on the card the mosque hands out: 8 letters and digits, without
/// the ones that look alike.
abstract final class LinkCode {
  static final _shape = RegExp(r'^[A-HJ-NP-Z2-9]{8}$');

  /// The code in what was scanned or typed, or null when there is none.
  /// Reads `masjidparents://link?code=ABCD2345` and `abcd-2345`.
  static String? parse(String text) {
    final trimmed = text.trim();
    final code = trimmed.contains('://')
        ? Uri.tryParse(trimmed)?.queryParameters['code'] ?? ''
        : trimmed;
    final plain = latinDigits(
      code,
    ).replaceAll(RegExp(r'[\s\-–]+'), '').toUpperCase();
    return _shape.hasMatch(plain) ? plain : null;
  }
}

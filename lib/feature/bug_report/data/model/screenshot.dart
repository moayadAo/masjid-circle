import 'package:flutter/foundation.dart';

/// A picture the server accepts with a report.
@immutable
class Screenshot {
  const Screenshot._(this.bytes, this.type);

  static const maxBytes = 5 * 1024 * 1024;

  /// Null when it is not a picture the server can read. Looks at the content:
  /// phones name every picture `.jpg`.
  static Screenshot? of(Uint8List bytes) {
    final type = _typeOf(bytes);
    return type == null ? null : Screenshot._(bytes, type);
  }

  final Uint8List bytes;

  /// `jpeg`, `png` or `webp`.
  final String type;

  bool get isTooLarge => bytes.length > maxBytes;
  String get mimeType => 'image/$type';
  String get fileName => 'screenshot.$type';

  static String? _typeOf(Uint8List b) {
    bool has(int at, List<int> signature) =>
        b.length >= at + signature.length &&
        listEquals(b.sublist(at, at + signature.length), signature);
    if (has(0, const [0xFF, 0xD8, 0xFF])) return 'jpeg';
    if (has(0, const [0x89, 0x50, 0x4E, 0x47])) return 'png';
    // RIFF....WEBP
    final isWebp =
        has(0, const [0x52, 0x49, 0x46, 0x46]) &&
        has(8, const [0x57, 0x45, 0x42, 0x50]);
    return isWebp ? 'webp' : null;
  }
}

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:masjid/feature/bug_report/data/model/screenshot.dart';

/// Why a picture could not be added, in words for the user.
class ScreenshotProblem implements Exception {
  const ScreenshotProblem(this.message);
  final String message;
}

abstract interface class ScreenshotPicker {
  /// Null when the user changed their mind. Throws a [ScreenshotProblem].
  Future<Screenshot?> pick({required bool fromCamera});
}

class PhoneScreenshotPicker implements ScreenshotPicker {
  const PhoneScreenshotPicker();

  @override
  Future<Screenshot?> pick({required bool fromCamera}) async {
    final Uint8List bytes;
    try {
      // The phone makes it smaller, so a weak connection can carry it.
      final file = await ImagePicker().pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      bytes = await file.readAsBytes();
    } on PlatformException catch (e) {
      throw ScreenshotProblem(
        e.code.contains('access_denied')
            ? 'لا يملك التطبيق إذن الوصول. اسمح به من إعدادات الهاتف.'
            : 'تعذر فتح الصورة. جرّب صورة أخرى.',
      );
    }
    final screenshot = Screenshot.of(bytes);
    if (screenshot == null) {
      throw const ScreenshotProblem('نوع الصورة غير مدعوم. جرّب صورة أخرى.');
    }
    if (screenshot.isTooLarge) {
      throw const ScreenshotProblem('حجم الصورة أكبر من 5 ميغابايت.');
    }
    return screenshot;
  }
}

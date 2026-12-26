import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/fonts.dart';

/// Call once before comparing screens with their pictures in `test/goldens/`.
Future<void> readyForPictures() async {
  await loadFonts();
  final files = goldenFileComparator as LocalFileComparator;
  goldenFileComparator = _AlmostEqual(files.basedir.resolve('x.dart'));
}

/// Letters are drawn with slightly different edges on another processor. That
/// is not a change of the screen.
class _AlmostEqual extends LocalFileComparator {
  _AlmostEqual(super.testFile);

  static const _tolerance = 0.002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) return true;
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}

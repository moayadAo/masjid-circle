import 'dart:io';

import 'package:flutter/services.dart';
import 'package:masjid/core/design_app/typography/font_app.dart';

/// Draws real letters and icons. Without it a test paints every letter as a
/// box, which also makes every text far wider than on a phone.
Future<void> loadFonts() async {
  final texts = FontLoader(FontApp.family);
  for (final file in Directory('assets').listSync(recursive: true)) {
    if (file is File && file.path.endsWith('.ttf')) texts.addFont(_read(file));
  }
  await texts.load();

  final flutter = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  await (FontLoader('MaterialIcons')..addFont(_read(icons))).load();
}

Future<ByteData> _read(File file) async =>
    ByteData.sublistView(await file.readAsBytes());

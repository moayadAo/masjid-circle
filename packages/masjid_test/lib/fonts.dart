import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Draws real letters and icons. Without it a test paints every letter as a
/// box, which also makes every text far wider than on a phone.
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = await rootBundle.loadString('FontManifest.json');
  for (final entry in jsonDecode(manifest) as List) {
    final font = entry as Map<String, dynamic>;
    final loader = FontLoader(font['family'] as String);
    for (final file in font['fonts'] as List) {
      loader.addFont(
        rootBundle.load((file as Map<String, dynamic>)['asset'] as String),
      );
    }
    await loader.load();
  }
}

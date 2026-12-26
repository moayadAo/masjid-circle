import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/screens.dart';

/// Every text can be read in the sun. On purpose without `loadFonts`: this
/// measures drawn pixels, and the solid test letters have no soft edges that
/// would count as a paler colour.
void main() {
  for (final name in screens.keys) {
    for (final dark in [false, true]) {
      testWidgets('$name is readable${dark ? ' in the dark' : ''}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        // Wide, because these letters are.
        await showScreen(tester, name, size: const Size(800, 915), dark: dark);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
        await closeApp(tester);
      });
    }
  }
}

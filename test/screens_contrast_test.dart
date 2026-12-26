import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/screens.dart';

/// Every text can be read in the sun. On purpose without `loadFonts`: this
/// measures drawn pixels, and the solid test letters have no soft edges that
/// would count as a paler colour.
void main() {
  for (final MapEntry(key: name, value: page) in mainScreens.entries) {
    testWidgets('$name is readable', (tester) async {
      final semantics = tester.ensureSemantics();
      // Wide, because these letters are.
      final phone = await showScreen(
        tester,
        page(),
        size: const Size(800, 915),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
      await leaveScreen(tester, phone);
    });
  }
}

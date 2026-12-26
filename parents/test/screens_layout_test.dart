import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/fonts.dart';

import 'support/app.dart';
import 'support/screens.dart';

/// Every screen on a small and a large phone, with normal and enlarged text:
/// nothing is cut off, and everything can be pressed and spoken.
void main() {
  setUpAll(loadFonts);

  for (final name in screens.keys) {
    group(name, () {
      for (final (size, textScale) in const [
        (Size(360, 640), 1.0),
        (Size(360, 640), 1.3),
        (Size(412, 915), 1.0),
        (Size(412, 915), 1.3),
      ]) {
        testWidgets('fits ${size.width.toInt()} wide, text x$textScale', (
          tester,
        ) async {
          await showScreen(tester, name, size: size, textScale: textScale);
          expect(tester.takeException(), isNull);
          await closeApp(tester);
        });
      }

      testWidgets('can be pressed and spoken', (tester) async {
        final semantics = tester.ensureSemantics();
        await showScreen(tester, name);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
        await closeApp(tester);
      });
    });
  }
}

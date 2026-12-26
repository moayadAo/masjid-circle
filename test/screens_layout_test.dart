import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_test/fonts.dart';

import 'support/screens.dart';

/// Every main screen on a small and a large phone, with normal and enlarged
/// text: nothing is cut off, and everything can be pressed and spoken.
void main() {
  setUpAll(loadFonts);

  testWidgets('a form starts on the day of the server, not of the phone', (
    tester,
  ) async {
    for (final name in ['recording a recitation', 'recording an exam']) {
      final phone = await showScreen(
        tester,
        mainScreens[name]!(),
        size: const Size(412, 915),
      );
      final today = isoDate(phone.engine.now().toLocal());
      expect(today, isNot(isoDate(DateTime.now())));
      expect(find.textContaining(today), findsWidgets, reason: name);
      await leaveScreen(tester, phone);
    }
  });

  for (final MapEntry(key: name, value: page) in mainScreens.entries) {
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
          final phone = await showScreen(
            tester,
            page(),
            size: size,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          await leaveScreen(tester, phone);
        });
      }

      testWidgets('can be pressed and spoken', (tester) async {
        final semantics = tester.ensureSemantics();
        final phone = await showScreen(
          tester,
          page(),
          size: const Size(412, 915),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
        await leaveScreen(tester, phone);
      });
    });
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/pictures.dart';

import 'support/app.dart';
import 'support/screens.dart';

Future<ResponseBody> _broken(RequestOptions request) async =>
    FakeServer.error(500, 'boom');

/// The screens as pictures. They change only on purpose; docs/TESTING.md says
/// how.
void main() {
  setUpAll(readyForPictures);

  final empty = except('/children', (_) async => ok('children_none'));

  for (final (name, state, answer, size, textScale, dark) in [
    for (final name in screens.keys)
      (name, 'loaded', recorded, const Size(412, 915), 1.0, false),
    for (final name in ['my children', 'summary', 'news', 'recitations'])
      (name, 'loaded', recorded, const Size(412, 915), 1.0, true),
    for (final name in ['my children', 'creating an account', 'summary'])
      (name, 'loaded', recorded, const Size(360, 640), 1.3, false),
    ('my children', 'empty', empty, const Size(412, 915), 1.0, false),
    ('my children', 'error', _broken, const Size(412, 915), 1.0, false),
  ]) {
    final file =
        '${name.replaceAll(RegExp('[ ,]+'), '_')}_${state}_'
        '${size.width.toInt()}${dark ? '_dark' : ''}.png';
    testWidgets(file, (tester) async {
      debugDisableShadows = false;
      await showScreen(
        tester,
        name,
        answer: answer,
        size: size,
        textScale: textScale,
        dark: dark,
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$file'),
      );
      await closeApp(tester);
      debugDisableShadows = true;
    });
  }
}

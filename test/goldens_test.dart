import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/fonts.dart';

import 'support/harness.dart';
import 'support/screens.dart';

typedef _Answer = Future<ResponseBody> Function(RequestOptions request);

Future<ResponseBody> _broken(RequestOptions request) async =>
    FakeServer.error(500, 'boom');

/// A first copy without circles, students, sessions or recitations.
Future<ResponseBody> _nothing(RequestOptions request) async {
  if (!request.path.endsWith('/bootstrap')) {
    return FakeServer.json(200, {'data': <Object>[]});
  }
  final snapshot = fixture('snapshot');
  final data = snapshot['data'] as Map<String, dynamic>;
  for (final key in ['circles', 'recent_sessions', 'recent_recitations']) {
    data[key] = <Object>[];
  }
  return FakeServer.json(200, snapshot);
}

/// The five screens a teacher or an examiner spends the day in, as pictures.
/// They change only on purpose; docs/TESTING.md says how.
void main() {
  setUpAll(() async {
    await loadFonts();
    final files = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _AlmostEqual(files.basedir.resolve('x.dart'));
  });

  /// By screen: the states it can be in, each with the server that causes it.
  /// The recitation form and the attendance of a session have no empty state.
  const states = <String, Map<String, _Answer>>{
    'my circles': {
      'loaded': recordedAnswers,
      'empty': _nothing,
      'error': _broken,
    },
    'attendance': {'loaded': recordedAnswers, 'error': _broken},
    'recording a recitation': {'loaded': recordedAnswers, 'empty': _nothing},
    'a student': {'loaded': recordedAnswers, 'error': _broken},
    "the examiner's home": {
      'loaded': recordedAnswers,
      'empty': _nothing,
      'error': _broken,
    },
  };

  for (final MapEntry(key: name, value: servers) in states.entries) {
    for (final MapEntry(key: state, value: server) in servers.entries) {
      // The tightest and the most common phone.
      for (final (size, textScale, dark) in [
        (const Size(360, 640), 1.3, false),
        (const Size(412, 915), 1.0, false),
        if (state == 'loaded') (const Size(412, 915), 1.0, true),
      ]) {
        final file =
            '${name.replaceAll(RegExp(r"[' ]+"), '_')}_${state}_'
            '${size.width.toInt()}${dark ? '_dark' : ''}.png';
        testWidgets(file, (tester) async {
          debugDisableShadows = false;
          final phone = await showScreen(
            tester,
            mainScreens[name]!(),
            size: size,
            textScale: textScale,
            dark: dark,
            answer: server,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$file'),
          );
          await leaveScreen(tester, phone);
          debugDisableShadows = true;
        });
      }
    }
  }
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

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The code of the app or package whose tests are running.
class Source {
  Source()
    : files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
          .toList();

  final List<File> files;

  /// Lines matching [pattern], except in files under [allowed].
  List<String> find(RegExp pattern, {List<String> allowed = const []}) => [
    for (final file in files)
      if (!allowed.any(file.path.startsWith))
        for (final (i, line) in file.readAsLinesSync().indexed)
          if (pattern.hasMatch(line) && !line.trimLeft().startsWith('//'))
            '${file.path}:${i + 1}: ${line.trim()}',
  ];
}

/// The rules of docs/STANDARDS.md that hold in every app and package here.
/// Each list names the files that are the reason for the rule.
void commonRules({
  List<String> addresses = const [],
  List<String> network = const [],
  List<String> logs = const [],
  List<String> theme = const [],
  List<String> spinners = const [],
}) {
  final source = Source();

  test('server addresses live in one place', () {
    expect(
      source.find(RegExp(r'''https?://|['"]api/'''), allowed: addresses),
      isEmpty,
    );
  });

  test('only the network layer knows Dio', () {
    expect(source.find(RegExp('package:dio/'), allowed: network), isEmpty);
  });

  test('nothing prints: logs of a phone can hold students\' data', () {
    expect(
      source.find(RegExp(r'\b(print|debugPrint|log)\('), allowed: logs),
      isEmpty,
    );
  });

  test('the font has its name in one place', () {
    expect(source.find(RegExp('''fontFamily: ['"]''')), isEmpty);
  });

  test('colours come from the theme, so the dark look has them too', () {
    expect(
      source.find(
        RegExp(r'\bColor\(0x|\bColors\.(?!transparent\b)'),
        allowed: theme,
      ),
      isEmpty,
    );
  });

  test('waiting looks the same everywhere', () {
    expect(
      source.find(RegExp(r'\bCircularProgressIndicator\('), allowed: spinners),
      isEmpty,
    );
  });

  test('every icon button says what it does', () {
    final silent = <String>[];
    for (final file in source.files) {
      final code = file.readAsStringSync();
      for (final match in RegExp(
        r'\bIconButton(\.(filled|outlined|filledTonal))?\(',
      ).allMatches(code)) {
        if (!_call(code, match.end).contains('tooltip:')) {
          silent.add('${file.path}: ${match.group(0)}');
        }
      }
    }
    expect(silent, isEmpty);
  });
}

/// The arguments of a call, from just after its opening bracket.
String _call(String source, int start) {
  var depth = 1;
  var end = start;
  while (depth > 0 && end < source.length) {
    depth += switch (source[end]) {
      '(' => 1,
      ')' => -1,
      _ => 0,
    };
    end++;
  }
  return source.substring(start, end);
}

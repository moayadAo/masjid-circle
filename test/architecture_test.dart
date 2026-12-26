import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/design_app/typography/font_app.dart';

/// Keeps the rules of docs/STANDARDS.md true without relying on reviewers.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
      .toList();

  /// Lines of `lib/` matching [pattern], except in files under [allowed].
  List<String> find(RegExp pattern, {List<String> allowed = const []}) => [
    for (final file in files)
      if (!allowed.any(file.path.startsWith))
        for (final (i, line) in file.readAsLinesSync().indexed)
          if (pattern.hasMatch(line) && !line.trimLeft().startsWith('//'))
            '${file.path}:${i + 1}: ${line.trim()}',
  ];

  test('server addresses live in AppEnv and EndPoint only', () {
    expect(
      find(
        RegExp(r'''https?://|['"]api/'''),
        allowed: ['lib/core/env/', 'lib/core/network/api/end_point.dart'],
      ),
      isEmpty,
    );
  });

  test('only the network layer knows Dio', () {
    expect(
      find(
        RegExp('package:dio/'),
        allowed: [
          'lib/core/network/',
          'lib/core/error/failure.dart',
          'lib/core/di/',
        ],
      ),
      isEmpty,
    );
  });

  test('only one file knows Firebase', () {
    expect(
      find(
        RegExp('package:firebase_'),
        allowed: ['lib/feature/notifications/data/push/firebase_push.dart'],
      ),
      isEmpty,
    );
  });

  test('saves leave the phone through the sync engine only', () {
    expect(
      find(
        RegExp(r'\.enqueue\(|EndPoint\.sync\b'),
        allowed: ['lib/core/sync/', 'lib/feature/sync_center/data/'],
      ),
      isEmpty,
    );
  });

  test('nothing prints: logs of a phone can hold students\' data', () {
    expect(
      find(
        RegExp(r'\b(print|debugPrint|log)\('),
        allowed: [
          'lib/core/network/api/dio_consumer.dart',
          'lib/core/error/failure.dart',
          'lib/core/bloc_state/',
          'lib/core/app_info/',
        ],
      ),
      isEmpty,
    );
  });

  test('the font on screen is the one in the app', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- family: ${FontApp.family}\n'),
    );
    expect(find(RegExp('''fontFamily: ['"]''')), isEmpty);
  });

  test('screens read permissions, never role names', () {
    expect(
      find(RegExp("'(main_teacher|assistant_teacher|attendance_officer)'")),
      isEmpty,
    );
  });

  test('core never imports a feature, except where the app is wired', () {
    expect([
      for (final hit in find(
        RegExp('package:masjid/feature/'),
        allowed: [
          'lib/core/di/',
          'lib/feature/',
          'lib/routing/',
          'lib/app',
          'lib/main.dart',
        ],
      ))
        if (!hit.contains('lib/shared/app_providers/')) hit,
    ], isEmpty);
  });

  test('presentation never builds a service or calls the server itself', () {
    expect(
      find(
        RegExp(r'apiConsumer\.|ServiceImpl\('),
        allowed: ['lib/core/'],
      ).where((hit) => hit.contains('/presentation/')),
      isEmpty,
    );
  });

  test('colours come from the theme, so the dark look has them too', () {
    expect(
      find(
        RegExp(r'\bColor\(0x|\bColors\.(?!transparent\b)'),
        allowed: ['lib/core/design_app/theme/'],
      ),
      isEmpty,
    );
  });

  test('waiting looks the same everywhere', () {
    expect(
      find(
        RegExp(r'\bCircularProgressIndicator\('),
        allowed: ['lib/core/widgets/states/'],
      ),
      isEmpty,
    );
  });

  test('every icon button says what it does', () {
    final silent = [
      for (final file in files)
        for (final match in RegExp(
          r'\bIconButton(\.(filled|outlined|filledTonal))?\(',
        ).allMatches(file.readAsStringSync()))
          if (!_call(file.readAsStringSync(), match.end).contains('tooltip:'))
            '${file.path}: ${match.group(0)}',
    ];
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

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/design_app/typography/font_app.dart';
import 'package:masjid_test/source_rules.dart';

void main() {
  commonRules(
    addresses: ['lib/env/'],
    network: ['lib/network/', 'lib/error/failure.dart'],
    logs: [
      'lib/network/api/dio_consumer.dart',
      'lib/error/failure.dart',
      'lib/bloc_state/',
      'lib/app_info/',
    ],
    theme: ['lib/design_app/theme/'],
    spinners: ['lib/widgets/states/'],
  );

  test('the font on screen is the one in this package', () {
    final name = FontApp.family.split('/').last;
    expect(FontApp.family, 'packages/masjid_core/$name');
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- family: $name\n'),
    );
  });
}

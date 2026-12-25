import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/env/app_env.dart';
import 'package:masjid/core/env/env_badge.dart';

void main() {
  const live = 'https://alzahraa-api.cronica-co.com/';

  test('a build without settings talks to production', () {
    expect(AppEnv.name, 'production');
    expect(AppEnv.apiBaseUrl, live);
    expect(AppEnv.problem, isNull);
  });

  for (final (name, url, ok) in [
    ('staging', 'https://staging.example.com', true),
    ('staging', live, false),
    ('staging', 'https://alzahraa-api.cronica-co.com', false),
    ('production', 'https://staging.example.com/', false),
    ('staging', 'staging.example.com', false),
    ('staging', '', false),
  ]) {
    test('$name with "$url" is ${ok ? 'accepted' : 'refused'}', () {
      expect(AppEnv.check(name: name, url: url), ok ? isNull : isNotNull);
    });
  }

  testWidgets('only a test build shows the badge', (tester) async {
    for (final visible in [true, false]) {
      await tester.pumpWidget(
        EnvBadge(visible: visible, child: const SizedBox()),
      );
      expect(find.byType(Banner), visible ? findsOneWidget : findsNothing);
    }
  });
}

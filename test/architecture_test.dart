import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/source_rules.dart';

/// Keeps the rules of docs/STANDARDS.md true without relying on reviewers.
void main() {
  commonRules(
    addresses: ['lib/core/network/api/end_point.dart'],
    network: ['lib/core/di/'],
  );

  final find = Source().find;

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
}

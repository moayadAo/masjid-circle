import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_test/source_rules.dart';

/// Keeps the rules of docs/STANDARDS.md true without relying on reviewers.
void main() {
  commonRules(
    addresses: ['lib/core/end_point.dart'],
    network: ['lib/core/di.dart'],
  );

  final find = Source().find;

  test('nothing of the teachers\' app is in this one', () {
    expect(find(RegExp('package:masjid/')), isEmpty);
  });

  test('screens never call the server themselves', () {
    expect(
      find(RegExp('ApiConsumer|EndPoint'), allowed: ['lib/core/']).where(
        (hit) => hit.contains('/presentation/') || hit.contains('/widgets/'),
      ),
      isEmpty,
    );
  });
}

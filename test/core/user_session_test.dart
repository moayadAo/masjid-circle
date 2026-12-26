import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/storage/hive_key.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid_core/storage/token_store.dart';

import '../support/harness.dart';

void main() {
  late FakeHive hive;
  FakeTokens vault() => getIt<TokenStore>() as FakeTokens;

  setUp(() => hive = useFakeSession());

  test('the token is kept in the vault only', () async {
    await signIn();
    expect(vault().token, 'tok');
    expect(hive.values.containsKey(HiveKey.token), isFalse);

    await UserSession.clear();
    expect(vault().token, isNull);
    expect(hive.values, isEmpty);
  });

  test('an update from an older version stays signed in', () async {
    hive.values.addAll({HiveKey.token: 'old', HiveKey.userId: 2});
    await UserSession.init();
    expect(UserSession.token, 'old');
    expect(vault().token, 'old');
    expect(hive.values.containsKey(HiveKey.token), isFalse);
  });

  test('a token left by an earlier installation is not used', () async {
    vault().token = 'left';
    await UserSession.init();
    expect(UserSession.isSignedIn, isFalse);
    expect(vault().token, isNull);
  });
}

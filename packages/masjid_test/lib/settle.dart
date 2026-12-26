import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Lets requests finish and screens follow, without waiting for shimmers.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// Runs [action] in the same zone as the screens. Work a screen has started
/// never finishes inside `runAsync`, so waiting for it there would hang.
Future<T> during<T>(WidgetTester tester, Future<T> Function() action) async {
  late T result;
  var done = false;
  Object? error;
  unawaited(
    action().then(
      (value) {
        result = value;
        done = true;
      },
      onError: (Object e) {
        error = e;
        done = true;
      },
    ),
  );
  for (var i = 0; i < 20 && !done; i++) {
    await settle(tester);
  }
  if (error != null) throw error!;
  if (!done) fail('The action did not finish.');
  return result;
}

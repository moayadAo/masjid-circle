import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/share/share_images.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';

import '../support/harness.dart';

void main() {
  test('a long list is cut into pages, an empty one is a page', () {
    expect(inPages([1, 2, 3, 4, 5], 2), [
      [1, 2],
      [3, 4],
      [5],
    ]);
    expect(inPages(<int>[], 2), [isEmpty]);
  });

  testWidgets('every page is a picture in full length', (tester) async {
    final folder = Directory.systemTemp.createTempSync('share_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    Map<Object?, Object?>? shared;
    tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => folder.path,
      )
      ..setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'),
        (call) async {
          shared = call.arguments as Map<Object?, Object?>;
          return 'ok';
        },
      );

    // A phone in the dark look: what is shared is still light.
    await pumpScreen(
      tester,
      Theme(data: AppTheme.dark, child: const SizedBox()),
    );
    Brightness? look;
    bool? done;
    // Drawing needs real time, and frames that only the test can give.
    await tester.runAsync(() async {
      unawaited(
        shareAsImages(
          tester.element(find.byType(SizedBox).first),
          pages: [
            Builder(
              builder: (context) {
                look = Theme.of(context).brightness;
                return const SizedBox(width: 100, height: 2000);
              },
            ),
            const SizedBox(width: 100, height: 50),
          ],
          fileName: 'report',
          text: 'تقرير',
        ).then((ok) => done = ok),
      );
      for (var i = 0; i < 100 && done == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });

    expect(done, isTrue);
    expect(look, Brightness.light);
    expect(shared!['text'], 'تقرير');
    expect(shared!['paths'], hasLength(2));
    // The height is in bytes 20 to 23 of a PNG, here 2.5 times as large.
    final png = File('${folder.path}/report_1.png').readAsBytesSync();
    expect(ByteData.sublistView(png, 20, 24).getUint32(0), 5000);
  });
}

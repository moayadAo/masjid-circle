import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:masjid/core/design_app/theme/app_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the phone's share sheet with a picture of each of [pages], in full
/// length. False when no picture could be made.
///
/// A page needs a width of its own. The size of the phone's text does not
/// change it.
Future<bool> shareAsImages(
  BuildContext context, {
  required List<Widget> pages,
  required String fileName,
  required String text,
}) async {
  final overlay = Overlay.of(context);
  final files = <XFile>[];
  final folder = await getTemporaryDirectory();
  // One at a time: a long report in one go takes too much memory.
  for (final (i, page) in pages.indexed) {
    final bytes = await _picture(overlay, page);
    if (bytes == null) return false;
    final file = File('${folder.path}/${fileName}_${i + 1}.png');
    await file.writeAsBytes(bytes, flush: true);
    files.add(XFile(file.path));
  }
  if (files.isEmpty) return false;
  await SharePlus.instance.share(ShareParams(files: files, text: text));
  return true;
}

Future<List<int>?> _picture(OverlayState overlay, Widget page) async {
  final key = GlobalKey();
  // Beside the screen, not `Offstage`, which would not paint it.
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -10000,
      top: 0,
      child: MediaQuery.withNoTextScaling(
        // Whoever receives it may print it, so it is light on every phone.
        child: Theme(
          data: AppTheme.light,
          child: Material(
            color: Colors.transparent,
            child: RepaintBoundary(key: key, child: page),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    // One frame to lay it out, one for the picture to be complete.
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: 2.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}

/// [items] in groups of up to [size], for the pages of a report.
/// One empty group when there are none.
List<List<T>> inPages<T>(List<T> items, int size) => items.isEmpty
    ? [[]]
    : [
        for (var i = 0; i < items.length; i += size)
          items.skip(i).take(size).toList(),
      ];

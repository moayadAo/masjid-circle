import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid_core/format/day_label.dart';

/// `yyyy-MM-dd` as people say it: «اليوم»، «أمس»، «الأربعاء 23/12». Today is
/// the server's, because a phone's clock can be wrong.
String shownDay(String iso) =>
    dayLabel(iso, getIt<SyncEngine>().now().toLocal());

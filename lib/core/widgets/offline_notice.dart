import 'package:flutter/material.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/notice_strip.dart';

/// Says that the screen shows the copy on this phone, and how old it is.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final engine = getIt<SyncEngine>();
    return ValueListenableBuilder(
      valueListenable: engine.status,
      builder: (context, status, _) {
        final updated = status.updatedAt;
        return NoticeStrip(
          icon: Icons.cloud_off_outlined,
          text: updated == null
              ? 'أنت غير متصل بالإنترنت.'
              : 'أنت غير متصل. آخر تحديث: ${agoLabel(updated, engine.now())}.',
        );
      },
    );
  }
}

import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// Everything that is sent besides what the user writes, so that nothing
/// leaves the phone without them knowing.
class AutoInfo extends StatelessWidget {
  const AutoInfo({super.key, required this.about});

  final ProblemContext about;

  @override
  Widget build(BuildContext context) {
    final rows = {
      'إصدار التطبيق': [about.appVersion, ?about.buildNumber].join('+'),
      'النظام': about.osVersion ?? about.platform,
      'الجهاز': about.deviceModel,
      'الشاشة': about.screen,
      'آخر خطأ': about.errorCode,
      'آخر طلب لم ينجح': about.requestPath,
      'رقم الحلقة': about.circleId?.toString(),
    };
    final style = AppTextStyle.bodyMd(context).copyWith(fontSize: 13);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: const Border(),
      title: Text(
        'معلومات تُرسل تلقائيًا',
        style: AppTextStyle.labelLg(context, null, 14),
      ),
      children: [
        for (final MapEntry(:key, :value) in rows.entries)
          if (value != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      key,
                      style: style.copyWith(
                        color: context.colors.mutedForeground,
                      ),
                    ),
                  ),
                  Expanded(flex: 3, child: Text(ltr(value), style: style)),
                ],
              ),
            ),
      ],
    );
  }
}

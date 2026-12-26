import 'package:flutter/services.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';

/// The report arrived. Its number is what the user asks about later.
class SentView extends StatelessWidget {
  const SentView({super.key, required this.report});

  final SentBugReport report;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: report.reference));
    if (context.mounted) AppToast.success(context, 'نُسخ رقم البلاغ');
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: context.colors.primary,
            size: 72,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'تم استلام بلاغك برقم ${ltr(report.reference)}، شكرًا لك',
            textAlign: TextAlign.center,
            style: AppTextStyle.headlineMd(context),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'تجد حالته في «بلاغاتي».',
            textAlign: TextAlign.center,
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => _copy(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.copy_rounded),
            label: const Text('نسخ رقم البلاغ'),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            child: const Text('تم'),
          ),
        ],
      ),
    ),
  );
}

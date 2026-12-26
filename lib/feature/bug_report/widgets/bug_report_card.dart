import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';

/// One report in «بلاغاتي».
class BugReportCard extends StatelessWidget {
  const BugReportCard({super.key, required this.report});

  final SentBugReport report;

  (Color, Color) get _colors => switch (report.status) {
    BugReportStatus.received ||
    BugReportStatus.inReview => (AppColor.late, AppColor.onTertiaryContainer),
    BugReportStatus.forwarded => (AppColor.present, AppColor.onPresent),
    BugReportStatus.duplicate ||
    BugReportStatus.closed ||
    BugReportStatus.unknown => (
      AppColor.surfaceContainerHigh,
      AppColor.onSurfaceVariant,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    final small = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: AppColor.onSurfaceVariant, fontSize: 13);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColor.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(report.title, style: AppTextStyle.labelLg(context, null, 15)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  report.statusLabel,
                  style: small.copyWith(color: foreground),
                ),
              ),
              Text(ltr(report.reference), style: small),
              if (report.jiraKey case final key?) Text(ltr(key), style: small),
              if (report.createdAt case final time?)
                Text(ltr(isoDate(time.toLocal())), style: small),
            ],
          ),
        ],
      ),
    );
  }
}

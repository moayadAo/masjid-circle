import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// One line of the inbox: unread ones stand out, deleted ones fade.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.notification,
    required this.now,
    required this.onTap,
  });

  final AppNotification notification;
  final DateTime now;

  /// Null when there is nothing to open and nothing to mark.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final small = AppTextStyle.caption(context);
    return Semantics(
      label: n.isRead ? null : 'غير مقروء',
      child: Opacity(
        opacity: n.isRevoked ? 0.55 : 1,
        child: Material(
          color: context.colors.card,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(switch (n.kind) {
                    NotificationKind.recitation => Icons.menu_book_outlined,
                    NotificationKind.juzExam ||
                    NotificationKind.awqafExam => Icons.quiz_outlined,
                    NotificationKind.attendanceReminder =>
                      Icons.fact_check_outlined,
                    NotificationKind.circleAssigned => Icons.groups_outlined,
                    NotificationKind.helperGranted =>
                      Icons.volunteer_activism_outlined,
                    NotificationKind.bugReport => Icons.bug_report_outlined,
                    NotificationKind.announcement => Icons.campaign_outlined,
                    NotificationKind.other => Icons.notifications_outlined,
                  }, color: context.colors.mutedForeground),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: AppTextStyle.row(context).copyWith(
                            fontWeight: n.isRead ? FontWeight.w500 : null,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(n.body, style: AppTextStyle.bodyMd(context)),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          [
                            if (n.createdAt case final time?)
                              agoLabel(time, now),
                            if (n.isRevoked) 'حُذف السجل بعد الإشعار',
                          ].join('، '),
                          style: small,
                        ),
                      ],
                    ),
                  ),
                  if (!n.isRead)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: CircleAvatar(
                        radius: 5,
                        backgroundColor: context.colors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

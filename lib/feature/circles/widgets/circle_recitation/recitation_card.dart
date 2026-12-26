import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/sync_mark_chip.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/models/record_labels.dart';

import 'package:masjid/shared/ui/rating_badge.dart';

class RecitationCard extends StatelessWidget {
  final RecitationModel recitation;

  /// Off where the whole list is about one student.
  final bool showStudent;

  /// What can be done with it, beside the rating.
  final Widget? actions;

  const RecitationCard({
    super.key,
    required this.recitation,
    this.showStudent = true,
    this.actions,
  });

  String get _typeLabel => switch (recitation.recitationType) {
    'pages' => 'تسميع صفحات',
    'ayah_range' => 'تسميع آيات',
    _ => 'تسميع سورة',
  };

  Color _borderColor(BuildContext context) {
    switch (recitation.rating) {
      case 'excellent':
        return context.colors.accentStrong;
      case 'very_good':
        return context.colors.primary;
      default:
        return context.colors.mutedForeground;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(16.r),
        border: Border(
          right: BorderSide(color: _borderColor(context), width: 4.w),
        ),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showStudent)
                      Text(
                        recitation.studentName ?? 'طالب لم يعد في الحلقة',
                        style: AppTextStyle.headlineMd(context).copyWith(
                          color: context.colors.primary,
                          fontSize: 18.sp,
                        ),
                      ),
                    if (recitation.teacherName != null) ...[
                      SizedBox(height: 2.h),
                      Text(
                        'المعلم: ${recitation.teacherName}',
                        style: AppTextStyle.bodyMd(context).copyWith(
                          color: context.colors.mutedForeground,
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                    SyncMarkChip(mark: recitation.sync),
                  ],
                ),
              ),
              RatingBadge(rating: recitation.rating),
              ?actions,
            ],
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 16.w,
            runSpacing: 6.h,
            children: [
              _InfoChip(
                icon: recitation.isPages
                    ? Icons.menu_book_rounded
                    : Icons.auto_stories_rounded,
                label: _typeLabel,
              ),
              if (recitation.rangeLabel case final range?)
                _InfoChip(
                  icon: Icons.format_list_numbered_rounded,
                  label: range,
                ),
              _InfoChip(
                icon: Icons.calendar_today_rounded,
                label: recitation.recitedAt,
              ),
            ],
          ),
          if (recitation.notes != null &&
              recitation.notes!.trim().isNotEmpty) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.only(top: 10.h),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: context.colors.muted)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notes_rounded,
                    size: 16.sp,
                    color: context.colors.mutedForeground,
                  ),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      recitation.notes!,
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.mutedForeground,
                        13,
                      ).copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15.sp, color: context.colors.mutedForeground),
        SizedBox(width: 5.w),
        Text(
          label,
          style: AppTextStyle.bodyMd(
            context,
          ).copyWith(color: context.colors.mutedForeground, fontSize: 13.sp),
        ),
      ],
    );
  }
}

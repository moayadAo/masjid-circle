import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/points/widgets/points_chip.dart';

class RecitationFormHeader extends StatelessWidget {
  const RecitationFormHeader({
    super.key,
    required this.studentName,
    required this.title,
    required this.onClose,
    this.points,
  });

  final String studentName;
  final String title;
  final VoidCallback onClose;
  final int? points;

  @override
  Widget build(BuildContext context) {
    final points = this.points;
    return SafeArea(
      bottom: false,
      child: Row(
        children: [
          IconButton.outlined(
            onPressed: onClose,
            tooltip: 'رجوع',
            style: IconButton.styleFrom(
              backgroundColor: context.colors.muted,
              side: BorderSide(color: context.colors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg.r),
              ),
            ),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: context.colors.foreground,
              size: AppIconSize.md.sp,
            ),
          ),
          AppSpacing.md.sbW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studentName,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(fontWeight: FontWeight.w700, fontSize: 20),
                ),
                Text(
                  title,
                  style: AppTextStyle.bodyMd(context).copyWith(
                    color: context.colors.mutedForeground,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (points != null) PointsChip(points: points),
        ],
      ),
    );
  }
}

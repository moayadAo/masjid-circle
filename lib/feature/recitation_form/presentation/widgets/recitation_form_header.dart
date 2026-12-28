import 'package:masjid/feature/points/widgets/points_chip.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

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
          IconButton(
            onPressed: onClose,
            tooltip: 'رجوع',
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(studentName, style: AppTextStyle.title(context)),
                Text(title, style: AppTextStyle.caption(context)),
              ],
            ),
          ),
          if (points != null) PointsChip(points: points),
        ],
      ),
    );
  }
}

import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:shimmer/shimmer.dart';

/// The students of a session while they are on their way.
class AttendanceSessionPageShimmer extends StatelessWidget {
  const AttendanceSessionPageShimmer({super.key});

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: AppColor.surfaceContainerHigh,
    highlightColor: AppColor.surfaceContainerLowest,
    child: ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, _) => Container(
        height: 104,
        decoration: BoxDecoration(
          color: AppColor.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
    ),
  );
}

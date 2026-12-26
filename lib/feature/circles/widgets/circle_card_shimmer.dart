import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:shimmer/shimmer.dart';

/// The circles while they are on their way.
class CircleListShimmer extends StatelessWidget {
  const CircleListShimmer({super.key});

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: context.colors.muted,
    highlightColor: context.colors.card,
    child: ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, _) => Container(
        height: 172,
        decoration: BoxDecoration(
          color: context.colors.muted,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
    ),
  );
}

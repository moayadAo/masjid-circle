import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/shared/models/record_labels.dart';

/// The colour of a rating, and of text on it, wherever one is shown.
(Color background, Color foreground) ratingColors(
  AppColors colors,
  String rating,
) => switch (rating) {
  'excellent' => (colors.accentSurface, colors.accentStrong),
  'very_good' => (colors.primarySurface, colors.primaryStrong),
  'good' => (colors.muted, colors.mutedForeground),
  'failed' => (colors.dangerSurface, colors.dangerStrong),
  _ => (colors.muted, colors.mutedForeground),
};

class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.rating});

  /// `excellent`, `very_good`, `good` or `failed`.
  final String rating;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = ratingColors(context.colors, rating);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        ratingLabel(rating),
        style: AppTextStyle.labelLg(context, foreground, null),
      ),
    );
  }
}

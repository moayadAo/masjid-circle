import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/shared/models/record_labels.dart';

/// The colour of a rating, and of text on it, wherever one is shown.
(Color background, Color foreground) ratingColors(String rating) =>
    switch (rating) {
      'excellent' => (AppColor.tertiaryContainer, AppColor.onTertiary),
      'very_good' => (
        AppColor.secondaryContainer,
        AppColor.onSecondaryContainer,
      ),
      'good' => (AppColor.surfaceVariant, AppColor.onSurfaceVariant),
      'failed' => (AppColor.error, AppColor.onError),
      _ => (AppColor.surfaceContainerHigh, AppColor.onSurfaceVariant),
    };

class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.rating});

  /// `excellent`, `very_good`, `good` or `failed`.
  final String rating;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = ratingColors(rating);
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

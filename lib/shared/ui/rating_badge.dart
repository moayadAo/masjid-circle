import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/shared/models/record_labels.dart';

class RatingBadge extends StatelessWidget {
  /// `excellent`, `very_good`, `good` or `failed`.
  final String rating;

  const RatingBadge({super.key, required this.rating});

  Color get _background {
    switch (rating) {
      case 'excellent':
        return AppColor.tertiaryContainer;
      case 'very_good':
        return AppColor.secondaryContainer;
      case 'good':
        return AppColor.surfaceVariant;
      case 'failed':
        return AppColor.error;
      default:
        return AppColor.surfaceContainerHigh;
    }
  }

  Color get _foreground {
    switch (rating) {
      case 'excellent':
        return AppColor.onTertiary;
      case 'very_good':
        return AppColor.onSecondaryContainer;
      case 'good':
        return AppColor.onSurfaceVariant;
      case 'failed':
        return AppColor.onError;
      default:
        return AppColor.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        ratingLabel(rating),
        style: AppTextStyle.labelLg(context, _foreground, null),
      ),
    );
  }
}

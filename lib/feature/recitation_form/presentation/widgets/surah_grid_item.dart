// surah_grid_item.dart
import 'package:flutter/material.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/spacing_system/icon_sizes.dart';
import 'package:masjid_core/design_app/spacing_system/radius.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:masjid_core/design_app/typography/style_app.dart';

class SurahGridItem extends StatelessWidget {
  final SurahModel surah;
  final bool isSelected;
  final VoidCallback onTap;

  const SurahGridItem({
    super.key,
    required this.surah,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm.h),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.primarySurface
              : context.colors.card,
          borderRadius: BorderRadius.circular(AppRadius.md.r),
          border: Border.all(
            color: isSelected ? context.colors.primary : context.colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: AppIconSize.md.r,
              backgroundColor: isSelected
                  ? context.colors.primary
                  : context.colors.muted,
              child: Text(
                '${surah.id}',
                style: AppTextStyle.labelLg(
                  context,
                  isSelected
                      ? context.colors.onPrimary
                      : context.colors.mutedForeground,
                  14.sp,
                ),
              ),
            ),
            AppSpacing.md.sbH,
            Text(
              surah.nameAr,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.labelLg(
                context,
                isSelected ? context.colors.primary : null,
                18.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

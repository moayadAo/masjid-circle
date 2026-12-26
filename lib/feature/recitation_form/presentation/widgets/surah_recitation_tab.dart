// surah_recitation_tab.dart
import 'package:flutter/material.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/spacing_system/icon_sizes.dart';
import 'package:masjid_core/design_app/spacing_system/radius.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:masjid_core/design_app/typography/style_app.dart';

class SurahRecitationTab extends StatelessWidget {
  final SurahModel? selectedSurah;
  final VoidCallback onTap;

  const SurahRecitationTab({
    super.key,
    required this.selectedSurah,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md.w,
          vertical: AppSpacing.md.h,
        ),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(AppRadius.md.r),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: context.colors.mutedForeground,
              size: AppIconSize.md.sp,
            ),
            Expanded(
              child: Text(
                selectedSurah?.nameAr ?? 'اختر السورة',
                textAlign: TextAlign.center,
                style: AppTextStyle.labelLg(
                  context,
                  selectedSurah == null ? context.colors.mutedForeground : null,
                  15.sp,
                ),
              ),
            ),
            Icon(
              Icons.menu_book_rounded,
              color: context.colors.primary,
              size: AppIconSize.md.sp,
            ),
          ],
        ),
      ),
    );
  }
}

// notes_field.dart
import 'package:flutter/material.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/spacing_system/radius.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:masjid_core/design_app/typography/style_app.dart';

class NotesField extends StatelessWidget {
  final TextEditingController controller;

  final ValueChanged<String>? onChanged;

  const NotesField({super.key, required this.controller, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملاحظات (اختياري)',
          style: AppTextStyle.labelLg(context, null, 14.sp),
        ),
        AppSpacing.sm.sbH,
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLines: 3,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: AppTextStyle.bodyMd(context),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.colors.card,
            hintText: 'أضف ملاحظات حول التسميع...',
            hintStyle: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground, fontSize: 14.sp),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md.r),
              borderSide: BorderSide(color: context.colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md.r),
              borderSide: BorderSide(color: context.colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md.r),
              borderSide: BorderSide(color: context.colors.primary, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter_svg/flutter_svg.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// Whose app this is, above the way into it.
class LoginHeaderWidget extends StatelessWidget {
  const LoginHeaderWidget({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: SvgPicture.asset(
          'assets/logo/logo_with_background.svg',
          width: 88,
          height: 88,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Text('أثرٌ يبقى', style: AppTextStyle.figure(context)),
      Text(
        'إلهي أنت مقصودي ورضاك مطلوبي',
        textAlign: TextAlign.center,
        style: AppTextStyle.caption(context).copyWith(fontSize: 16),
      ),
    ],
  );
}

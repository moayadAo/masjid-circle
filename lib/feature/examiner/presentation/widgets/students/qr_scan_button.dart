import 'package:masjid/core/constant/export_theme_files.dart';

class QrScanButton extends StatelessWidget {
  final VoidCallback onTap;

  const QrScanButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.primary,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
          child: Column(
            children: [
              Container(
                width: 64.w,
                height: 64.w,
                decoration: BoxDecoration(
                  color: context.colors.onPrimary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.qr_code_scanner_rounded,
                  color: context.colors.onPrimary,
                  size: 36.sp,
                ),
              ),
              12.sbH,
              Text(
                'بدء مسح QR',
                style: AppTextStyle.headlineMd(
                  context,
                ).copyWith(color: context.colors.onPrimary),
              ),
              4.sbH,
              Text(
                'امسح بطاقة الطالب للاختبار أو التسميع',
                style: AppTextStyle.labelLg(
                  context,
                  context.colors.onPrimary,
                  13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

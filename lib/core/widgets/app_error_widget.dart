import 'package:masjid/core/constant/export_theme_files.dart';

/// Why something could not be shown, with a way to ask again.
class AppErrorWidget extends StatelessWidget {
  const AppErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;

  /// Null when asking again would not help.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColor.errorContainer,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppColor.onErrorContainer,
          size: 40,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyle.bodyMd(
            context,
          ).copyWith(color: AppColor.onErrorContainer),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ],
    ),
  );
}

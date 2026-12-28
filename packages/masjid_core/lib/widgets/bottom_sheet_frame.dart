import 'package:masjid_core/constant/export_theme_files.dart';

/// Opens a form that slides up, above the keyboard.
Future<T?> showFormSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // A swipe would close it without saying what became of the form.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: builder,
    );

/// The look of every bottom sheet: handle, title, content.
class BottomSheetFrame extends StatelessWidget {
  const BottomSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Color? titleColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: context.colors.card,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colors.border,
                    borderRadius: BorderRadius.circular(AppRadius.xxl),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(color: titleColor ?? context.colors.foreground),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: context.colors.mutedForeground),
                ),
              const SizedBox(height: AppSpacing.lg),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

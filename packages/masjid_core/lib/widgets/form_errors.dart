import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/form_failure.dart';

/// A form input with the server's message under it.
class FieldErrorSlot extends StatelessWidget {
  const FieldErrorSlot({super.key, required this.error, required this.child});

  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    // Same tree with and without an error, so inputs keep their text and focus.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                textDirection: TextDirection.rtl,
                style: AppTextStyle.bodyMd(
                  context,
                ).copyWith(color: context.colors.danger, fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }
}

/// What went wrong with the last save, above the inputs.
class FormFailureBanner extends StatelessWidget {
  const FormFailureBanner({
    super.key,
    required this.failure,
    required this.visibleFields,
    this.onRetry,
    this.timeoutText,
  });

  final Failure? failure;
  final Set<String> visibleFields;
  final VoidCallback? onRetry;

  /// For a form whose saves carry no id: sending it twice is not harmless.
  final String? timeoutText;

  @override
  Widget build(BuildContext context) {
    final failure = this.failure;
    final text = failure is TimeoutFailure && timeoutText != null
        ? timeoutText
        : failure?.bannerFor(visibleFields);
    if (failure == null || text == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.dangerSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          children: [
            Icon(
              failure.canRetry
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline_rounded,
              color: context.colors.danger,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: AppTextStyle.bodyMd(
                  context,
                ).copyWith(color: context.colors.foreground),
              ),
            ),
            if (failure.canRetry && onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text('إعادة المحاولة'),
              ),
          ],
        ),
      ),
    );
  }
}

/// A row of a group with its message, which needs the room the rows have.
class GroupErrorSlot extends StatelessWidget {
  const GroupErrorSlot({super.key, required this.error, required this.child});

  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: error == null ? 0 : AppSpacing.sm),
    child: FieldErrorSlot(error: error, child: child),
  );
}

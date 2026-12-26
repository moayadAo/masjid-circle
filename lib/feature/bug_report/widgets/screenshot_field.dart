import 'package:masjid/feature/bug_report/data/model/screenshot.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// Adds one picture of the problem, shows it, and takes it out again.
class ScreenshotField extends StatelessWidget {
  const ScreenshotField({
    super.key,
    required this.screenshot,
    required this.onPick,
    required this.onRemove,
  });

  final Screenshot? screenshot;
  final void Function({required bool fromCamera}) onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final screenshot = this.screenshot;
    if (screenshot == null) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton.icon(
            onPressed: () => onPick(fromCamera: false),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('من الصور'),
          ),
          OutlinedButton.icon(
            onPressed: () => onPick(fromCamera: true),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('من الكاميرا'),
          ),
        ],
      );
    }
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Image.memory(
            screenshot.bytes,
            height: 140,
            width: 100,
            cacheHeight: 420,
            fit: BoxFit.cover,
            semanticLabel: 'الصورة المرفقة',
            errorBuilder: (_, _, _) => const SizedBox(
              height: 140,
              width: 100,
              child: Icon(Icons.image_outlined),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: TextButton.icon(
            onPressed: onRemove,
            style: TextButton.styleFrom(foregroundColor: context.colors.danger),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('إزالة الصورة'),
          ),
        ),
      ],
    );
  }
}

import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/ui/rating_badge.dart';

/// The four ratings beside each other, best first, each one press.
class RatingChoice extends StatelessWidget {
  const RatingChoice({super.key, required this.value, required this.onChanged});

  /// `excellent`, `very_good`, `good` or `failed`; null before choosing.
  final String? value;
  final ValueChanged<String> onChanged;

  static const _icons = {
    'excellent': Icons.star_rounded,
    'very_good': Icons.thumb_up_alt_outlined,
    'good': Icons.check_circle_outline_rounded,
    'failed': Icons.replay_rounded,
  };

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, MapEntry(key: rating, value: icon))
            in _icons.entries.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Option(
              rating: rating,
              icon: icon,
              selected: value == rating,
              onTap: () => onChanged(rating),
            ),
          ),
        ],
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.rating,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String rating;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = ratingColors(context.colors, rating);
    final color = selected ? foreground : context.colors.mutedForeground;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? background : context.colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(
              color: selected ? foreground : context.colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    ratingLabel(rating),
                    textAlign: TextAlign.center,
                    style: AppTextStyle.labelLg(context, color, 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

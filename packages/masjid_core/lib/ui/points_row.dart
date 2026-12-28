import 'package:masjid_core/constant/export_theme_files.dart';

/// `+5` or `-5`, in the colour of what it means.
class SignedPoints extends StatelessWidget {
  const SignedPoints({super.key, required this.points, this.cancelled = false});

  final int points;
  final bool cancelled;

  @override
  Widget build(BuildContext context) => Text(
    points > 0 ? '+$points' : '$points',
    textDirection: TextDirection.ltr,
    style: AppTextStyle.title(context).copyWith(
      fontWeight: FontWeight.w700,
      color: cancelled
          ? context.colors.mutedForeground
          : points < 0
          ? context.colors.dangerStrong
          : context.colors.successStrong,
      decoration: cancelled ? TextDecoration.lineThrough : null,
    ),
  );
}

/// One row in a grouped list of points.
class PointsRowCard extends StatelessWidget {
  const PointsRowCard({
    super.key,
    required this.children,
    required this.trailing,
  });

  final List<Widget> children;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        trailing,
      ],
    ),
  );
}

import 'package:masjid/feature/points/data/model/point_entry.dart';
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
    style: AppTextStyle.headlineMd(context).copyWith(
      fontWeight: FontWeight.w700,
      color: cancelled
          ? context.colors.mutedForeground
          : points < 0
          ? context.colors.danger
          : context.colors.primary,
      decoration: cancelled ? TextDecoration.lineThrough : null,
    ),
  );
}

/// One movement: how much, what for, by whom and when.
class PointEntryTile extends StatelessWidget {
  const PointEntryTile({super.key, required this.entry, this.onUndo});

  final PointEntry entry;

  /// Takes the user's own deduction back. Null hides it.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final small = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground, fontSize: 13);
    final details = [
      ?entry.description,
      if (entry.reason case final reason?) 'السبب: $reason',
      ?entry.notes,
    ];
    return PointsRowCard(
      trailing: SignedPoints(points: entry.points),
      children: [
        Text(entry.typeLabel, style: AppTextStyle.labelLg(context, null, 15)),
        for (final line in details) Text(line, style: small),
        Text(
          [
            if (entry.actorName case final name?) 'بواسطة $name',
            entry.date,
          ].join('، '),
          style: small.copyWith(color: context.colors.mutedForeground),
        ),
        if (onUndo != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onUndo,
              icon: const Icon(Icons.undo_rounded, size: AppIconSize.sm),
              label: const Text('تراجع عن الخصم'),
            ),
          ),
      ],
    );
  }
}

/// The card of one row in a list of points.
class PointsRowCard extends StatelessWidget {
  const PointsRowCard({
    super.key,
    required this.children,
    required this.trailing,
  });

  final List<Widget> children;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
    ),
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

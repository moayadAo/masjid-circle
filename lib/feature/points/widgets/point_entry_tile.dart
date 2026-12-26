import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/points_row.dart';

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

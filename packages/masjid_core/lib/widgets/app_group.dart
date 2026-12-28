import 'package:masjid_core/constant/export_theme_files.dart';

/// Things that belong together, as rows of one surface with a line between
/// them. A long list does the same with `ListStateView.grouped`.
class AppGroup extends StatelessWidget {
  const AppGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const GroupLine(),
          child,
        ],
      ],
    ),
  );
}

/// One row of a group whose rows are built one at a time.
class GroupPart extends StatelessWidget {
  const GroupPart({
    super.key,
    required this.first,
    required this.last,
    required this.child,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.vertical(
      top: first ? const Radius.circular(AppRadius.lg) : Radius.zero,
      bottom: last ? const Radius.circular(AppRadius.lg) : Radius.zero,
    ),
    child: child,
  );
}

/// The line between two rows. It starts where their text does.
class GroupLine extends StatelessWidget {
  const GroupLine({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.card,
    child: Divider(
      height: 1,
      thickness: 1,
      indent: AppSpacing.md,
      color: context.colors.muted,
    ),
  );
}

/// A row of a group: what it is, more about it, and how it went.
class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.title,
    this.lines = const [],
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;

  /// Each on its own line, quieter than [title].
  final List<String> lines;
  final Widget? leading;
  final Widget? trailing;

  /// Opens something. The arrow says so.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyle.row(context)),
                  for (final line in lines)
                    Text(line, style: AppTextStyle.caption(context)),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            if (onTap != null) const OpensMark(),
          ],
        ),
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// The arrow of everything that opens another screen.
class OpensMark extends StatelessWidget {
  const OpensMark({super.key});

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.chevron_right_rounded, color: context.colors.mutedForeground);
}

/// The name of a part of a screen, above what is in it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: AppTextStyle.title(context)),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

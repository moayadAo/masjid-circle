import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_card.dart';

/// One subject of a report: its name, the number most people came to read, and
/// what that number is made of.
class FigureCard extends StatelessWidget {
  const FigureCard({
    super.key,
    required this.title,
    required this.children,
    this.figure,
  });

  final String title;
  final String? figure;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppTextStyle.title(context)),
            ),
            if (figure case final figure?)
              Text(
                figure,
                style: AppTextStyle.headlineMd(
                  context,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ...children,
      ],
    ),
  );
}

/// A name and its value at the two ends of a line, so that values stand below
/// each other.
class Fact extends StatelessWidget {
  const Fact(this.name, this.value, {super.key});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(name, style: AppTextStyle.caption(context))),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(value, style: AppTextStyle.labelLg(context, null, 15)),
          ),
        ],
      ),
    ),
  );
}

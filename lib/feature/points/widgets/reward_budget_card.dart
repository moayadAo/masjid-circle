import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';

/// What the teacher may still give away in this circle.
class RewardBudgetCard extends StatelessWidget {
  const RewardBudgetCard({
    super.key,
    required this.budget,
    required this.onOpenGrants,
  });

  final RewardBudget budget;
  final VoidCallback onOpenGrants;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColor.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onOpenGrants,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.card_giftcard_rounded,
                    color: AppColor.primaryContainer,
                    size: AppIconSize.sm,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'رصيد المكافآت حتى ${budget.periodEnd}',
                      style: AppTextStyle.labelLg(context, null, 15),
                    ),
                  ),
                  Text(
                    'السجل',
                    style: AppTextStyle.labelLg(context, AppColor.primary, 13),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    color: AppColor.primary,
                    size: AppIconSize.xs,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _Figure(label: 'المخصص', value: budget.total),
                  _Figure(label: 'المصروف', value: budget.spent),
                  _Figure(
                    label: 'المتبقي',
                    value: budget.remaining,
                    color: AppColor.primaryContainer,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: budget.total == 0
                        ? 0
                        : (budget.spent / budget.total).clamp(0, 1),
                    minHeight: 6,
                    color: AppColor.primaryContainer,
                    backgroundColor: AppColor.surfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: AppTextStyle.headlineMd(
            context,
          ).copyWith(color: color, fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: AppTextStyle.bodyMd(
            context,
          ).copyWith(color: AppColor.outline, fontSize: 13),
        ),
      ],
    ),
  );
}

import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// How a circle's students are listed.
enum StudentOrder {
  name('الاسم'),
  points('النقاط');

  const StudentOrder(this.label);
  final String label;

  /// The server's list comes by name already.
  List<LocalStudent>? sort(List<LocalStudent>? students) {
    if (students == null || this == name) return students;
    final position = {for (final (i, s) in students.indexed) s.id: i};
    return [...students]..sort((a, b) {
      final byPoints = (b.pointsTotal ?? 0).compareTo(a.pointsTotal ?? 0);
      return byPoints != 0
          ? byPoints
          : position[a.id]!.compareTo(position[b.id]!);
    });
  }
}

/// Above the students: what the numbers are, their order, and choosing
/// several of them.
class StudentsToolbar extends StatelessWidget {
  const StudentsToolbar({
    super.key,
    required this.balanceLabel,
    required this.order,
    required this.onOrder,
    required this.choosing,
    this.onChoose,
  });

  final String balanceLabel;
  final StudentOrder order;
  final ValueChanged<StudentOrder> onOrder;
  final bool choosing;

  /// Starts or ends choosing. Null hides it.
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                balanceLabel,
                style: AppTextStyle.bodyMd(
                  context,
                ).copyWith(color: context.colors.mutedForeground),
              ),
            ),
            SegmentedButton<StudentOrder>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                for (final order in StudentOrder.values)
                  ButtonSegment(value: order, label: Text(order.label)),
              ],
              selected: {order},
              onSelectionChanged: (choice) => onOrder(choice.single),
            ),
          ],
        ),
        if (onChoose != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onChoose,
              icon: Icon(
                choosing ? Icons.close_rounded : Icons.checklist_rounded,
                size: AppIconSize.sm,
              ),
              label: Text(choosing ? 'إلغاء الاختيار' : 'مكافأة عدة طلاب'),
            ),
          ),
      ],
    );
  }
}

/// Stays under the list while students are being chosen.
class RewardChosenBar extends StatelessWidget {
  const RewardChosenBar({
    super.key,
    required this.count,
    required this.onReward,
  });

  final int count;
  final VoidCallback onReward;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: FilledButton.icon(
        onPressed: count == 0 ? null : onReward,
        style: FilledButton.styleFrom(
          backgroundColor: context.colors.primary,
          minimumSize: const Size.fromHeight(52),
        ),
        icon: const Icon(Icons.card_giftcard_rounded),
        label: Text(count == 0 ? 'اختر الطلاب' : 'متابعة ($count)'),
      ),
    ),
  );
}

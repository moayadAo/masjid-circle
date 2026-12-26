import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/labeled_field.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';

class RelationshipField extends StatelessWidget {
  const RelationshipField({
    super.key,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final Relationship? value;
  final String? error;
  final ValueChanged<Relationship> onChanged;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'صلتك بالطالب',
    error: error,
    child: Wrap(
      spacing: AppSpacing.sm,
      children: [
        for (final relationship in Relationship.values)
          ChoiceChip(
            label: Text(relationship.label),
            selected: relationship == value,
            onSelected: (_) => onChanged(relationship),
          ),
      ],
    ),
  );
}

import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/labeled_field.dart';

class StudentIdInputField extends StatelessWidget {
  const StudentIdInputField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: 'رقم الطالب',
    error: null,
    child: TextField(
      controller: controller,
      textAlign: TextAlign.right,
      textCapitalization: TextCapitalization.characters,
      style: AppTextStyle.bodyMd(context),
      decoration: InputDecoration(
        // The form of the code, as it is printed on the card.
        hintText: 'STU-XXXXX',
        hintStyle: AppTextStyle.caption(context),
      ),
    ),
  );
}

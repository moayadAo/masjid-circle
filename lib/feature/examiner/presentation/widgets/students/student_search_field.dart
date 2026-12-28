import 'package:masjid_core/constant/export_theme_files.dart';

/// Finds a student by name while typing, or by the code of a card when it is
/// sent. One field, because an examiner has one question: who is this?
class StudentSearchField extends StatelessWidget {
  const StudentSearchField({
    super.key,
    required this.controller,
    required this.onName,
    required this.onCode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onName;
  final ValueChanged<String> onCode;

  /// `STU-ANAS0001`, also while it is still being typed.
  static bool _isCode(String text) => text.toUpperCase().startsWith('STU-');

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textInputAction: TextInputAction.search,
    onChanged: (text) {
      if (!_isCode(text.trim())) onName(text);
    },
    onSubmitted: (text) {
      if (_isCode(text.trim())) onCode(text.trim());
    },
    style: AppTextStyle.bodyMd(context),
    decoration: InputDecoration(
      labelText: 'اسم الطالب أو رمز بطاقته',
      floatingLabelBehavior: FloatingLabelBehavior.never,
      prefixIcon: Icon(
        Icons.search_rounded,
        color: context.colors.mutedForeground,
      ),
    ),
  );
}

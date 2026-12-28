import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// Most recitations have no note, so it takes one line until it is asked for.
class NotesField extends StatefulWidget {
  const NotesField({
    super.key,
    required this.controller,
    required this.mustShow,
    this.label = 'ملاحظة',
    this.maxLength,
    this.onChanged,
  });

  final TextEditingController controller;

  /// It is needed, or something is wrong with it, so it has to be in sight.
  final bool mustShow;
  final String label;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  @override
  State<NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<NotesField> {
  late bool _open = widget.controller.text.isNotEmpty;

  @override
  Widget build(BuildContext context) => !_open && !widget.mustShow
      ? InkWell(
          onTap: () => setState(() => _open = true),
          child: AppRow(
            title: 'إضافة ملاحظة',
            leading: Icon(
              Icons.edit_note_rounded,
              size: AppIconSize.sm,
              color: context.colors.mutedForeground,
            ),
            trailing: Icon(Icons.add_rounded, color: context.colors.primary),
          ),
        )
      : Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            // Only when asked for: the keyboard must not come by itself.
            autofocus: _open && widget.controller.text.isEmpty,
            minLines: 2,
            maxLines: 4,
            style: AppTextStyle.bodyMd(context),
            maxLength: widget.maxLength,
            decoration: InputDecoration(
              counterText: '',
              labelText: widget.label,
              alignLabelWithHint: true,
            ),
          ),
        );
}

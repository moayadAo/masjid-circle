import 'package:flutter/services.dart';
import 'package:masjid/core/constant/export_theme_files.dart';

/// A number between [min] and [max], typed or changed one by one.
class CounterField extends StatefulWidget {
  const CounterField({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    this.min = 1,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<CounterField> createState() => _CounterFieldState();
}

class _CounterFieldState extends State<CounterField> {
  late final _controller = TextEditingController(text: '${widget.value}');
  late final _focus = FocusNode()..addListener(_showValue);

  @override
  void didUpdateWidget(covariant CounterField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _showValue();
  }

  /// While typing, the text is the user's: 5 on the way to 570 is no value yet.
  void _showValue() {
    final text = '${widget.value}';
    if (!_focus.hasFocus && _controller.text != text) _controller.text = text;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _step(int by) {
    _focus.unfocus();
    _change(widget.value + by);
  }

  void _change(int value) =>
      widget.onChanged(value.clamp(widget.min, widget.max));

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.label,
            style: AppTextStyle.labelLg(context, null, 15.sp),
          ),
        ),
        // Minus on the left and plus on the right, as on a number line.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: Icons.remove_rounded,
                label: 'إنقاص ${widget.label}',
                onTap: () => _step(-1),
              ),
              Container(
                width: 72,
                height: 50,
                margin: EdgeInsets.symmetric(horizontal: AppSpacing.xs.w),
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(AppRadius.sm.r),
                  border: Border.all(color: context.colors.border),
                ),
                child: Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTextStyle.labelLg(context, null, 16.sp),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                      border: InputBorder.none,
                    ),
                    onChanged: (text) {
                      final value = int.tryParse(text);
                      if (value != null) _change(value);
                    },
                  ),
                ),
              ),
              _StepButton(
                icon: Icons.add_rounded,
                label: 'زيادة ${widget.label}',
                onTap: () => _step(1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm.r),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.sm.r),
          ),
          child: Icon(
            icon,
            color: context.colors.onPrimary,
            size: AppIconSize.sm.sp,
          ),
        ),
      ),
    );
  }
}

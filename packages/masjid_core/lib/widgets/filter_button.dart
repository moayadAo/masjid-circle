import 'package:masjid_core/constant/export_theme_files.dart';

/// Opens the filter of a list, and shows that one is on.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.isActive, required this.onTap});

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: isActive,
    child: OutlinedButton.icon(
      onPressed: onTap,
      style: isActive
          ? OutlinedButton.styleFrom(
              backgroundColor: context.colors.primary,
              foregroundColor: context.colors.onPrimary,
            )
          : null,
      icon: const Icon(Icons.filter_list_rounded, size: AppIconSize.sm),
      label: const Text('تصفية'),
    ),
  );
}

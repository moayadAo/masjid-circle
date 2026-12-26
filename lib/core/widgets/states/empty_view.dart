import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/states/state_message.dart';

/// Nothing to show, and that is no mistake.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.icon = Icons.inbox_outlined,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;

  /// What fills this place, when the title does not say it.
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => StateMessage(
    icon: icon,
    title: title,
    message: message,
    actions: [?action],
  );
}

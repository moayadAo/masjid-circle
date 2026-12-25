import 'package:flutter/widgets.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/user_session/user_session.dart';

/// Rebuilds its child whenever the user's permissions change.
class AccessBuilder extends StatelessWidget {
  const AccessBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AccessContext access) builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AccessContext>(
      valueListenable: UserSession.accessListenable,
      builder: (context, access, _) => builder(context, access),
    );
  }
}

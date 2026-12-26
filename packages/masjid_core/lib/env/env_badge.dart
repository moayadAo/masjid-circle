import 'package:flutter/material.dart';
import 'package:masjid_core/env/app_env.dart';

/// Marks every screen of a test build, so nobody takes it for the real app.
class EnvBadge extends StatelessWidget {
  const EnvBadge({
    super.key,
    required this.child,
    this.visible = !AppEnv.isProduction,
  });

  final Widget child;
  final bool visible;

  @override
  Widget build(BuildContext context) => visible
      ? Banner(
          message: 'تجريبي',
          textDirection: TextDirection.rtl,
          layoutDirection: TextDirection.rtl,
          location: BannerLocation.topStart,
          child: child,
        )
      : child;
}

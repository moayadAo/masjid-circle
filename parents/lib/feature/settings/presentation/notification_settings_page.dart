import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/push/push_source.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/remote/remote_report.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/settings/data/preferences_repository.dart';
import 'package:masjid_parents/feature/settings/presentation/preferences_cubit.dart';
import 'package:masjid_parents/feature/settings/widgets/settings_group.dart';

/// What the phone rings for.
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  final _cubit = PreferencesCubit(getIt());
  late final AppLifecycleListener _lifecycle;

  /// Switched off in the settings of the phone, where only the parent can
  /// change it.
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.load());
    unawaited(_look());
    _lifecycle = AppLifecycleListener(onResume: _look);
  }

  Future<void> _look() async {
    final allowed = await getIt<PushSource>().allowed();
    if (mounted) setState(() => _muted = allowed == false);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  Future<void> _change(RingFor kind, bool on) async {
    final failure = await _cubit.change(kind, on: on);
    if (failure != null && mounted) showFailure(context, failure);
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground);
    return BlocProvider<RemoteCubit<Preferences>>.value(
      value: _cubit,
      child: Scaffold(
        appBar: const PageAppBar(title: 'الإشعارات'),
        body: RemoteReport<Preferences>(
          header: _muted
              ? const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: NoticeStrip(
                    icon: Icons.notifications_off_outlined,
                    text:
                        'إشعارات التطبيق متوقفة في إعدادات هاتفك. '
                        'اسمح بها من هناك لتصلك.',
                  ),
                )
              : null,
          builder: (context, on) => [
            Text('نبّهني عند:', style: AppTextStyle.headlineMd(context)),
            const SizedBox(height: AppSpacing.sm),
            SettingsGroup(
              children: [
                for (final kind in RingFor.values)
                  SwitchListTile(
                    value: on.contains(kind),
                    onChanged: (on) => _change(kind, on),
                    title: Text(
                      kind.label,
                      style: AppTextStyle.bodyLg(context),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'رسائل إدارة المسجد تصلك دائمًا، وكل المستجدات تبقى ظاهرة في '
              'التطبيق.',
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}

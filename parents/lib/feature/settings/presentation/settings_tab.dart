import 'package:go_router/go_router.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/confirm_dialog.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/routing/routes.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool _leaving = false;

  Future<void> _logout() async {
    final sure = await confirm(
      context,
      title: 'تسجيل الخروج',
      message: 'تحتاج إلى رقم هاتفك وكلمة المرور للدخول مرة أخرى.',
      yes: 'خروج',
      no: 'إلغاء',
    );
    if (!sure || !mounted) return;
    setState(() => _leaving = true);
    await getIt<AccountRepository>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final session = getIt<GuardianSession>();
    final muted = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final guardian = session.guardian;
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (guardian != null)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      guardian.name,
                      style: AppTextStyle.headlineMd(context),
                    ),
                    Text('الهاتف: ${ltr(guardian.phone)}', style: muted),
                    if (guardian.mosque case final mosque?)
                      Text(mosque, style: muted),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'لتغيير الاسم أو الهاتف أو كلمة المرور راجع إدارة '
                      'المسجد.',
                      style: muted.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.secondary(
              label: 'إضافة ابن',
              icon: Icons.person_add_alt_rounded,
              onPressed: () => context.push(Routes.link),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.secondary(
              label: 'تسجيل الخروج',
              icon: Icons.logout_rounded,
              loading: _leaving,
              onPressed: _logout,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'الإصدار ${ltr(AppInfo.release)}',
              textAlign: TextAlign.center,
              style: muted.copyWith(fontSize: 13),
            ),
          ],
        );
      },
    );
  }
}

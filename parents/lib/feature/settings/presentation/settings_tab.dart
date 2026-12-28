import 'package:go_router/go_router.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/confirm_dialog.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/core/web_pages.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/settings/widgets/settings_group.dart';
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

  Future<void> _openPrivacy() async {
    final opened = await getIt<OpenPage>()(WebPages.privacy);
    if (!opened && mounted) {
      AppToast.warning(context, 'تعذّر فتح المتصفح على هذا الهاتف.');
    }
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
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.person_add_alt_rounded,
                  label: 'إضافة ابن',
                  onTap: () => context.push(Routes.link),
                ),
                SettingsRow(
                  icon: Icons.notifications_outlined,
                  label: 'الإشعارات',
                  hint: 'اختر ما ينبّهك إليه الهاتف',
                  onTap: () => context.push(Routes.notificationSettings),
                ),
                SettingsRow(
                  icon: Icons.privacy_tip_outlined,
                  label: 'سياسة الخصوصية',
                  leaves: true,
                  onTap: _openPrivacy,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.logout_rounded,
                  label: _leaving ? 'جارٍ تسجيل الخروج' : 'تسجيل الخروج',
                  onTap: _leaving ? null : _logout,
                ),
                SettingsRow(
                  icon: Icons.delete_outline_rounded,
                  label: 'حذف الحساب',
                  isDanger: true,
                  onTap: () => context.push(Routes.deleteAccount),
                ),
              ],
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

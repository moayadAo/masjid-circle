import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/states/state_message.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';

/// The mosque stopped this account.
class BlockedPage extends StatefulWidget {
  const BlockedPage({super.key});

  @override
  State<BlockedPage> createState() => _BlockedPageState();
}

class _BlockedPageState extends State<BlockedPage> {
  final AccountRepository _account = getIt();
  bool _checking = false;

  /// The router leaves this page by itself when the account works again.
  Future<void> _check() async {
    setState(() => _checking = true);
    final result = await _account.check();
    if (!mounted) return;
    setState(() => _checking = false);
    result.leftMap((failure) => showFailure(context, failure));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: StateMessage(
            icon: Icons.lock_outline_rounded,
            title: 'لا يمكنك استخدام التطبيق الآن',
            message: getIt<GuardianSession>().blockedBecause,
            actions: [
              AppButton(
                label: 'إعادة المحاولة',
                loading: _checking,
                onPressed: _check,
              ),
              AppButton.secondary(
                label: 'تسجيل الخروج',
                icon: Icons.logout_rounded,
                onPressed: _account.logout,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Asks before signing out. What was not sent yet would be lost with it, so
/// then it offers to send first.
Future<void> showLogoutConfirmDialog(BuildContext context) async {
  final unsent = await context.read<AuthCubit>().engine.unsent();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LogoutConfirmDialog(unsent: unsent),
  );
}

class _LogoutConfirmDialog extends StatelessWidget {
  const _LogoutConfirmDialog({required this.unsent});

  final int unsent;

  String get _message {
    if (unsent == 0) return 'هل تريد تسجيل الخروج من حسابك الآن؟';
    final saves = arabicCount(
      unsent,
      one: 'عملية واحدة لم تُرسل',
      two: 'عمليتان لم تُرسلا',
      few: 'عمليات لم تُرسل',
      many: 'عملية لم تُرسل',
    );
    return 'على هذا الجهاز $saves إلى الخادم بعد. '
        'ستضيع إذا سجّلت الخروج الآن.';
  }

  void _onState(BuildContext context, AuthState state) {
    if (state is LogoutSuccessState) {
      AppToast.success(context, 'تم تسجيل الخروج بنجاح');
      context.go(Routes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AuthCubit>();
    return BlocConsumer<AuthCubit, AuthState>(
      listener: _onState,
      builder: (context, state) => PopScope(
        canPop: state is! LogoutLoadingState,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            icon: Icon(Icons.logout_rounded, color: context.colors.danger),
            title: Text(
              'تسجيل الخروج',
              textAlign: TextAlign.center,
              style: AppTextStyle.headlineMd(
                context,
              ).copyWith(color: context.colors.primary),
            ),
            content: Text(
              state is LogoutUnsentState && unsent > 0
                  ? 'لم تُرسل كل العمليات. راجع مركز المزامنة، '
                        'أو سجّل الخروج دونها.'
                  : _message,
              style: AppTextStyle.bodyMd(context).copyWith(height: 1.5),
            ),
            actionsOverflowButtonSpacing: AppSpacing.xs,
            actions: state is LogoutLoadingState
                ? const [Center(child: LoadingIndicator())]
                : [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إلغاء'),
                    ),
                    TextButton(
                      onPressed: cubit.logout,
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.danger,
                      ),
                      child: Text(
                        unsent == 0 ? 'تسجيل الخروج' : 'خروج على أي حال',
                      ),
                    ),
                    if (unsent > 0)
                      FilledButton(
                        onPressed: () => cubit.logout(syncFirst: true),
                        child: const Text('مزامنة ثم خروج'),
                      ),
                  ],
          ),
        ),
      ),
    );
  }
}

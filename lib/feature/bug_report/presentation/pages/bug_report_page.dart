import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/core/widgets/labeled_field.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/bug_report/data/model/bug_report_draft.dart';
import 'package:masjid/feature/bug_report/presentation/cubit/bug_report_cubit.dart';
import 'package:masjid/feature/bug_report/widgets/auto_info.dart';
import 'package:masjid/feature/bug_report/widgets/screenshot_field.dart';
import 'package:masjid/feature/bug_report/widgets/sent_view.dart';

/// «إبلاغ عن مشكلة». [errorCode] is the error the user came from, if any.
class BugReportPage extends StatelessWidget {
  const BugReportPage({super.key, this.errorCode});

  final String? errorCode;

  void _onState(BuildContext context, BugReportState state) {
    if (state.isQueued) {
      AppToast.info(context, 'سيُرسل بلاغك وحده عند عودة الاتصال.');
      Navigator.pop(context);
    } else if (state.failure?.toast case final toast?) {
      AppToast.error(context, toast);
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BugReportCubit(
      repository: getIt(),
      diagnostics: getIt(),
      picker: getIt(),
    )..load(errorCode: errorCode),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColor.background,
        appBar: const PageAppBar(title: 'إبلاغ عن مشكلة'),
        body: BlocConsumer<BugReportCubit, BugReportState>(
          listenWhen: (before, now) =>
              before.failure != now.failure || before.isQueued != now.isQueued,
          listener: _onState,
          builder: (context, state) {
            if (state.sent case final sent?) return SentView(report: sent);
            final draft = state.draft;
            return draft == null
                ? const Center(child: LoadingIndicator())
                : _Form(state: state, draft: draft);
          },
        ),
      ),
    ),
  );
}

class _Form extends StatelessWidget {
  const _Form({required this.state, required this.draft});

  final BugReportState state;
  final BugReportDraft draft;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BugReportCubit>();
    final errors = state.errors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormFailureBanner(
            failure: state.failure,
            visibleFields: BugReportState.fields,
            onRetry: cubit.send,
          ),
          if (state.canSendLater) ...[
            OutlinedButton.icon(
              onPressed: cubit.sendLater,
              icon: const Icon(Icons.schedule_send_outlined),
              label: const Text('إرسال لاحقًا'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          IgnorePointer(
            ignoring: state.sending,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: 'ما المشكلة؟',
                  error: errors['description'],
                  child: PlainTextField(
                    initial: draft.description,
                    hint: 'ماذا كنت تفعل، وماذا حدث؟',
                    maxLength: BugReportDraft.maxText,
                    maxLines: 5,
                    onChanged: cubit.setDescription,
                  ),
                ),
                LabeledField(
                  label: 'كيف حدثت؟ (اختياري)',
                  error: errors['steps'],
                  child: PlainTextField(
                    initial: draft.steps,
                    hint: '1. فتحت الحلقة\n2. ضغطت حفظ',
                    maxLength: BugReportDraft.maxText,
                    maxLines: 4,
                    onChanged: cubit.setSteps,
                  ),
                ),
                LabeledField(
                  label: 'صورة للشاشة (اختياري)',
                  error: errors['screenshot'],
                  child: ScreenshotField(
                    screenshot: draft.screenshot,
                    onPick: cubit.addScreenshot,
                    onRemove: cubit.removeScreenshot,
                  ),
                ),
                Text(
                  'لا تكتب أرقام هواتف أو بيانات شخصية، '
                  'وتأكد أن الصورة لا تظهرها.',
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: AppColor.onSurfaceVariant, fontSize: 13),
                ),
                AutoInfo(about: draft.context),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: state.canSend ? cubit.send : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            child: state.sending
                ? const LoadingIndicator(width: 20, height: 20)
                : const Text('إرسال البلاغ'),
          ),
        ],
      ),
    );
  }
}

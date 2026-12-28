import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/form_failure.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/form_errors.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_parents/feature/account/presentation/submit_cubit.dart';

/// The frame of the account forms: why it failed, the inputs, and the button.
class AccountForm extends StatefulWidget {
  const AccountForm({
    super.key,
    required this.intro,
    this.heading,
    required this.fields,
    required this.button,
    required this.onSubmit,
    required this.timeoutText,
    required this.inputs,
    this.footer = const [],
    this.isDestructive = false,
  });

  final String intro;

  /// The name of the app, on the first screen.
  final String? heading;

  /// The names of the inputs on screen, as the server calls them.
  final Set<String> fields;
  final String button;

  /// The button takes something away for good.
  final bool isDestructive;
  final Future<void> Function() onSubmit;
  final String timeoutText;

  /// [submit] is for the keyboard of the last input.
  final List<Widget> Function(VoidCallback submit) inputs;
  final List<Widget> footer;

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  Future<void> _submit() async {
    await widget.onSubmit();
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) _showFirstProblem();
  }

  /// On a small phone it may be far above the button.
  void _showFirstProblem() {
    Element? problem;
    void look(Element element) {
      if (problem != null) return;
      final isProblem = switch (element.widget) {
        FormFailureBanner(:final failure) =>
          failure?.bannerFor(widget.fields) != null,
        NoticeStrip() => true,
        FieldErrorSlot(:final error) => error != null,
        _ => false,
      };
      if (isProblem) {
        problem = element;
      } else {
        element.visitChildren(look);
      }
    }

    context.visitChildElements(look);
    if (problem case final problem?) {
      Scrollable.ensureVisible(
        problem,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SubmitCubit, SubmitState>(
    listenWhen: (before, now) => before.failure != now.failure,
    listener: (context, state) {
      final failure = state.failure;
      // Too many tries stays on screen for as long as the button is off.
      if (failure == null || failure is RateLimitedFailure) return;
      if (failure.toast != null) showFailure(context, failure);
    },
    builder: (context, state) => SafeArea(
      child: AutofillGroup(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.heading case final heading?) ...[
                Text(heading, style: AppTextStyle.figure(context)),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(widget.intro, style: AppTextStyle.bodyMd(context)),
              const SizedBox(height: AppSpacing.lg),
              FormFailureBanner(
                failure: state.failure,
                visibleFields: widget.fields,
                timeoutText: widget.timeoutText,
              ),
              if (state.failure case final RateLimitedFailure failure) ...[
                NoticeStrip(
                  icon: Icons.hourglass_empty_rounded,
                  text: failure.message,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              ...widget.inputs(() => unawaited(_submit())),
              (widget.isDestructive ? AppButton.destructive : AppButton.new)(
                label: widget.button,
                loading: state.sending,
                onPressed: state.waiting ? null : _submit,
              ),
              ...widget.footer,
            ],
          ),
        ),
      ),
    ),
  );
}

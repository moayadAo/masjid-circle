import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/widgets/counter_field.dart';
import 'package:masjid/core/widgets/failure_toast.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid/feature/points/presentation/cubit/points_form_cubit.dart';

/// How many points, why, and a note. The same for a reward and a deduction.
class PointsFormFields<T> extends StatelessWidget {
  const PointsFormFields({
    super.key,
    required this.cubit,
    required this.max,
    required this.reasons,
    required this.color,
    required this.saveLabel,
    required this.onSave,
    this.quickAmounts = const [],
    this.info,
  });

  final PointsFormCubit<T> cubit;
  final int max;
  final List<PointsReason> reasons;
  final Color color;
  final String Function(int points) saveLabel;

  /// Pressing the button. It is off until the form can be saved.
  final VoidCallback onSave;
  final List<int> quickAmounts;

  /// What the chosen amount leads to, under it.
  final Widget Function(int points)? info;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PointsFormCubit<T>, PointsFormState<T>>(
      bloc: cubit,
      listenWhen: (before, now) => before.failure != now.failure,
      listener: (context, state) {
        final failure = state.failure;
        if (failure?.toast != null) showFailure(context, failure!);
      },
      builder: (context, state) {
        final quick = [
          for (final n in quickAmounts)
            if (n <= max) n,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            FormFailureBanner(
              failure: state.failure,
              visibleFields: state.visibleFields,
              onRetry: cubit.save,
            ),
            // After a lost answer only the same save may be repeated.
            IgnorePointer(
              ignoring: state.saving || state.unconfirmed,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FieldErrorSlot(
                    error: state.errorOf('points'),
                    child: CounterField(
                      label: 'عدد النقاط',
                      value: state.points,
                      max: max,
                      onChanged: cubit.setPoints,
                    ),
                  ),
                  if (quick.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final n in quick)
                          ChoiceChip(
                            label: Text('$n'),
                            selected: state.points == n,
                            onSelected: (_) => cubit.setPoints(n),
                          ),
                      ],
                    ),
                  ],
                  if (info != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    info!(state.points),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text('السبب', style: AppTextStyle.labelLg(context, null, 15)),
                  const SizedBox(height: AppSpacing.sm),
                  FieldErrorSlot(
                    error: state.errorOf('reason_code'),
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final reason in reasons)
                          ChoiceChip(
                            label: Text(reason.label),
                            selected: state.reason?.code == reason.code,
                            onSelected: (_) => cubit.setReason(reason),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FieldErrorSlot(
                    error: state.errorOf('note'),
                    child: TextField(
                      onChanged: cubit.setNote,
                      maxLines: 2,
                      maxLength: 500,
                      style: AppTextStyle.bodyMd(context),
                      decoration: InputDecoration(
                        labelText: state.reason?.needsNote ?? false
                            ? 'التوضيح (مطلوب)'
                            : 'ملاحظة (اختياري)',
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: state.canSave(max: max) ? onSave : null,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
              ),
              child: state.saving
                  ? const LoadingIndicator(
                      width: 20,
                      height: 20,
                      color: AppColor.onPrimary,
                    )
                  : Text(
                      saveLabel(state.points),
                      style: AppTextStyle.labelLg(
                        context,
                        state.canSave(max: max) ? AppColor.onPrimary : null,
                        16,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// A sheet's content while the server has not said what is allowed.
class PointsSheetWaiting extends StatelessWidget {
  const PointsSheetWaiting({
    super.key,
    required this.message,
    required this.onRetry,
  });

  /// Null while still waiting.
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: LoadingIndicator(),
      );
    }
    return Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyle.bodyLg(context),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('إعادة المحاولة'),
        ),
      ],
    );
  }
}

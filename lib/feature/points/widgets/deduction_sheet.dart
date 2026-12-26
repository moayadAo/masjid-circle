import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/points/data/model/deductions.dart';
import 'package:masjid/feature/points/data/remote/deductions_service.dart';
import 'package:masjid/feature/points/presentation/cubit/deduct_points_cubit.dart';
import 'package:masjid/feature/points/widgets/points_form_fields.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/widgets/bottom_sheet_frame.dart';
import 'package:masjid_core/widgets/confirm_dialog.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Deducts points from a student. True when their points may have changed.
Future<bool> showDeduction(
  BuildContext context, {
  required int studentId,
  required String studentName,
  required int circleId,
}) async {
  final service = getIt<DeductionsService>();
  return await showFormSheet<bool>(
        context,
        (_) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => DeductionPreviewCubit(
                () => service.preview(studentId: studentId, circleId: circleId),
              )..load(),
            ),
            BlocProvider(
              create: (context) => DeductPointsCubit(
                service: service,
                preview: context.read(),
                studentId: studentId,
                circleId: circleId,
              ),
            ),
          ],
          child: DeductionSheet(studentName: studentName),
        ),
      ) ??
      false;
}

class DeductionSheet extends StatelessWidget {
  const DeductionSheet({super.key, required this.studentName});

  final String studentName;

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<DeductPointsCubit>();
    final form = cubit.state;
    // Repeating a save whose answer was lost: it was confirmed before.
    final yes =
        form.unconfirmed ||
        await confirm(
          context,
          title: 'تأكيد الخصم',
          message:
              'سيتم خصم ${pointsCount(form.points)} من $studentName '
              'بسبب: ${form.reason!.label}. متابعة؟',
          yes: 'خصم',
          no: 'إلغاء',
        );
    if (yes && !cubit.isClosed) await cubit.save();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DeductPointsCubit>();
    final deduction = cubit.state.result;
    final preview = context.watch<DeductionPreviewCubit>().state;
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(
            context,
            cubit.state.unconfirmed || cubit.state.result != null,
          );
        }
      },
      child: BottomSheetFrame(
        title: deduction == null ? 'خصم نقاط' : 'تم الخصم',
        subtitle: studentName,
        titleColor: context.colors.danger,
        child: deduction != null
            ? _Done(
                deduction: deduction,
                window: preview.data?.undoWindow ?? Duration.zero,
              )
            : _form(context, cubit, preview),
      ),
    );
  }

  Widget _form(
    BuildContext context,
    DeductPointsCubit cubit,
    RemoteState<DeductionPreview> state,
  ) {
    final preview = state.data;
    if (preview == null) {
      final failure = state.failure;
      return PointsSheetWaiting(
        message: failure == null
            ? null
            : failure.isUnreachable
            ? 'الخصم يتطلب اتصالًا بالإنترنت، ليتأكد الخادم من رصيد الطالب.'
            : failure.message,
        onRetry: context.read<DeductionPreviewCubit>().load,
      );
    }
    if (!preview.enabled) {
      return Text(
        'الخصم غير مفعّل في هذا المسجد حاليًا.',
        style: AppTextStyle.bodyLg(context),
      );
    }
    if (preview.maxAllowed == 0 && !cubit.state.unconfirmed) {
      return Text(
        preview.balance <= 0
            ? 'لا رصيد لدى الطالب للخصم منه.'
            : 'بلغت حدّ الخصم من هذا الطالب في هذه الفترة.',
        style: AppTextStyle.bodyLg(context),
      );
    }
    return PointsFormFields(
      cubit: cubit,
      max: preview.maxAllowed,
      reasons: preview.reasons,
      destructive: true,
      saveLabel: (points) => 'خصم ${pointsCount(points)}',
      info: (points) => _BalanceChange(
        before: preview.balance,
        after: preview.balance - points,
        max: preview.maxAllowed,
      ),
      onSave: () => _confirm(context),
    );
  }
}

class _BalanceChange extends StatelessWidget {
  const _BalanceChange({
    required this.before,
    required this.after,
    required this.max,
  });

  final int before;
  final int after;
  final int max;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.bodyLg(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('الرصيد الحالي $before', style: style),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Icon(Icons.arrow_forward, size: AppIconSize.sm),
            ),
            Text(
              'بعد الخصم $after',
              style: style.copyWith(
                color: context.colors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Text(
          'يمكنك خصم ${pointsCount(max)} كحد أقصى الآن',
          style: AppTextStyle.bodyMd(
            context,
          ).copyWith(color: context.colors.mutedForeground),
        ),
      ],
    );
  }
}

/// The new balance, and a way back from a slip of the finger.
class _Done extends StatelessWidget {
  const _Done({required this.deduction, required this.window});

  final Deduction deduction;
  final Duration window;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => UndoDeductionCubit(
        service: getIt(),
        deductionId: deduction.id,
        window: window,
      ),
      child: BlocConsumer<UndoDeductionCubit, RemoteState<int>>(
        listener: (context, state) {
          if (state.data case final balance?) {
            AppToast.success(context, 'تم التراجع. الرصيد الآن $balance');
            Navigator.pop(context, true);
          } else if (state.failure case final failure?) {
            showFailure(context, failure);
          }
        },
        builder: (context, state) {
          final undo = context.read<UndoDeductionCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'خُصمت ${pointsCount(deduction.points)}. '
                'الرصيد الآن ${deduction.balance}.',
                style: AppTextStyle.bodyLg(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.loading)
                const LoadingIndicator()
              else if (deduction.canUndo && undo.inTime)
                OutlinedButton.icon(
                  onPressed: undo.load,
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('تراجع عن الخصم'),
                ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('تم'),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/error/form_failure.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/core/widgets/failure_toast.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/new_session_cubit.dart';

/// Starts a session. Closes with the session to go to, or null if cancelled.
class AddSessionBottomSheet extends StatefulWidget {
  final int circleId;

  const AddSessionBottomSheet({super.key, required this.circleId});

  @override
  State<AddSessionBottomSheet> createState() => _AddSessionBottomSheetState();
}

class _AddSessionBottomSheetState extends State<AddSessionBottomSheet> {
  final _notesController = TextEditingController();
  // By the server's clock: the phone's may be wrong.
  final _today = DateUtils.dateOnly(getIt<SyncEngine>().now().toLocal());
  late DateTime _selectedDate = _today;

  static const _fields = {'date', 'notes'};

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: _today,
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() => _selectedDate = picked);
    context.read<NewSessionCubit>().dateChanged();
  }

  void _submit() {
    context.read<NewSessionCubit>().start(
      circleId: widget.circleId,
      date: isoDate(_selectedDate),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );
  }

  void _onState(BuildContext context, NewSessionState state) {
    switch (state.result) {
      case SessionStarted(:final session):
        Navigator.pop(context, session);
      case SessionNotStarted(:final failure):
        if (failure.toast != null) showFailure(context, failure);
      case SessionExists() || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NewSessionCubit, NewSessionState>(
      listener: _onState,
      builder: _buildSheet,
    );
  }

  Widget _buildSheet(BuildContext context, NewSessionState state) {
    final Failure? failure;
    final AttendanceSessionModel? existing;
    switch (state.result) {
      case SessionNotStarted(failure: final f):
        (failure, existing) = (f, null);
      case SessionExists(:final session):
        (failure, existing) = (null, session);
      case SessionStarted() || null:
        (failure, existing) = (null, null);
    }
    final errors = {
      ...?failure?.errorsFor(_fields),
      if (existing != null) 'date': 'توجد جلسة لهذا اليوم في هذه الحلقة.',
    };
    return Directionality(
      textDirection: .rtl,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppRadius.xxl),
            topRight: Radius.circular(AppRadius.xxl),
          ),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.md),
              width: 48,
              height: 6,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(AppRadius.xxl),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title
                  Text(
                    'إضافة جلسة حضور جديدة',
                    style: AppTextStyle.headlineMd(
                      context,
                    ).copyWith(color: context.colors.primary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'يرجى تحديد التاريخ وإضافة أي ملاحظات للجلسة',
                    style: AppTextStyle.bodyMd(
                      context,
                    ).copyWith(color: context.colors.mutedForeground),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  FormFailureBanner(
                    failure: failure,
                    visibleFields: _fields,
                    onRetry: _submit,
                  ),

                  // ── Date picker ─────────────────────────────
                  Text(
                    'التاريخ *',
                    style: AppTextStyle.labelLg(
                      context,
                      context.colors.mutedForeground,
                      null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FieldErrorSlot(
                    error: errors['date'],
                    child: GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.muted,
                          border: Border.all(color: context.colors.border),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isoDate(_selectedDate),
                              style: AppTextStyle.bodyMd(
                                context,
                              ).copyWith(color: context.colors.foreground),
                            ),
                            Icon(
                              Icons.calendar_today_outlined,
                              color: context.colors.mutedForeground,
                              size: AppIconSize.sm,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (existing != null)
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context, existing),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('فتح الجلسة الموجودة'),
                    ),

                  const SizedBox(height: AppSpacing.md),

                  // ── Notes ────────────────────────────────────
                  Text(
                    'ملاحظات (اختياري)',
                    style: AppTextStyle.labelLg(
                      context,
                      context.colors.mutedForeground,
                      null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FieldErrorSlot(
                    error: errors['notes'],
                    child: TextField(
                      controller: _notesController,
                      maxLines: 3,
                      textAlign: TextAlign.right,
                      style: AppTextStyle.bodyMd(context),
                      decoration: InputDecoration(
                        hintText: 'أدخل أي ملاحظات خاصة بالجلسة...',
                        hintStyle: AppTextStyle.bodyMd(
                          context,
                        ).copyWith(color: context.colors.mutedForeground),
                        filled: true,
                        fillColor: context.colors.muted,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: BorderSide(color: context.colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: BorderSide(color: context.colors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: BorderSide(
                            color: context.colors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // ── Submit button ────────────────────────────
                  AppButton(
                    label: 'بدء التسجيل',
                    icon: Icons.add_circle_outline,
                    loading: state.starting,
                    onPressed: _submit,
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // Cancel
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'إلغاء',
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.mutedForeground,
                        null,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

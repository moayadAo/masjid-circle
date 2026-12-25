import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/core/widgets/save_feedback.dart';

import '../../../../core/di/service_locator.dart';
import '../../data/models/recitation_input.dart';
import '../../data/remote/surah_local_service.dart';
import '../cubit/recitation_form_cubit.dart';
import '../cubit/recitation_form_state.dart';
import '../widgets/notes_field.dart';
import '../widgets/pages_recitation_tab.dart';
import '../widgets/rating_selector.dart';
import '../widgets/recitation_confirm_button.dart';
import '../widgets/recitation_form_header.dart';
import '../widgets/recitation_type_tab_bar.dart';
import '../widgets/surah_picker_bottom_sheet.dart';
import '../widgets/surah_recitation_tab.dart';

class RecitationFormPage extends StatelessWidget {
  final int studentId;
  final String studentName;
  final int circleId;
  final int cycleId;

  /// Values to start from, when a refused recitation is corrected.
  final RecitationInput? initial;

  /// The refused recitation this one takes the place of.
  final String? replaces;

  const RecitationFormPage({
    super.key,
    required this.studentId,
    required this.studentName,
    required this.circleId,
    required this.cycleId,
    this.initial,
    this.replaces,
  });

  RecitationFormCubit _createCubit() {
    final cubit = RecitationFormCubit(repository: getIt(), replaces: replaces);
    final input = initial;
    if (input != null) {
      cubit.startFrom(input, surahs: getIt<SurahLocalService>().getSurahs);
    }
    return cubit;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _createCubit(),
      child: _RecitationFormView(
        studentId: studentId,
        studentName: studentName,
        circleId: circleId,
        cycleId: cycleId,
        initial: initial,
      ),
    );
  }
}

class _RecitationFormView extends StatefulWidget {
  final int studentId;
  final String studentName;
  final int circleId;
  final int cycleId;
  final RecitationInput? initial;

  const _RecitationFormView({
    required this.studentId,
    required this.studentName,
    required this.circleId,
    required this.cycleId,
    this.initial,
  });

  @override
  State<_RecitationFormView> createState() => _RecitationFormViewState();
}

class _RecitationFormViewState extends State<_RecitationFormView> {
  late final _notesController = TextEditingController(
    text: widget.initial?.notes,
  );
  late DateTime _selectedDate =
      DateTime.tryParse(widget.initial?.recitedAt ?? '') ?? DateTime.now();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  DateTime _todayOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String get _selectedIsoDate => isoDate(_selectedDate);

  Future<void> _pickDate(BuildContext context) async {
    final today = _todayOnly();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(today) ? today : _selectedDate,
      firstDate: DateTime(2020),
      lastDate: today,
    );

    if (picked == null) return;

    if (!context.mounted) return;
    setState(() => _selectedDate = picked);
    context.read<RecitationFormCubit>().fieldEdited('recited_at');
  }

  Future<void> _openSurahPicker(BuildContext context) async {
    final cubit = context.read<RecitationFormCubit>();
    final surah = await showSurahPickerBottomSheet(
      context,
      currentSurah: cubit.state.selectedSurah,
    );
    if (surah != null) {
      cubit.selectSurah(surah);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: keyboardPadding),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      // Wrap everything inside a Material widget to satisfy InkWells and inputs
      child: Material(
        color:
            Colors.transparent, // Keeps our bottom sheet's original appearance
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: BoxDecoration(
            color: AppColor.background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl.r),
            ),
          ),
          child: SafeArea(
            top: false,
            child: BlocConsumer<RecitationFormCubit, RecitationFormState>(
              listener: (context, state) {
                final outcome = state.outcome;
                if (outcome == null) return;
                showSaveOutcome(context, outcome, saved: 'تم تسجيل التسميع');
                if (state.submissionStatus ==
                    RecitationSubmissionStatus.success) {
                  Navigator.pop(context);
                }
              },
              builder: (context, state) {
                final cubit = context.read<RecitationFormCubit>();
                final isLoading =
                    state.submissionStatus ==
                    RecitationSubmissionStatus.loading;
                final errors = state.fieldErrors;

                void submit() => cubit.submit(
                  cycleId: widget.cycleId,
                  circleId: widget.circleId,
                  studentId: widget.studentId,
                  studentName: widget.studentName,
                  recitedAt: _selectedIsoDate,
                  notes: _notesController.text,
                );

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.md.w,
                          AppSpacing.md.h,
                          AppSpacing.md.w,
                          AppSpacing.lg.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            RecitationFormHeader(
                              studentName: widget.studentName,
                              onClose: () => Navigator.pop(context),
                            ),
                            AppSpacing.lg.sbH,
                            FormFailureBanner(
                              failure: state.failure,
                              visibleFields: state.visibleFields,
                              onRetry: submit,
                            ),
                            RecitationTypeTabBar(
                              selectedTab: state.selectedTab,
                              onChanged: cubit.changeTab,
                            ),
                            AppSpacing.lg.sbH,
                            if (state.selectedTab == RecitationFormTab.pages)
                              PagesRecitationTab(
                                fromPage: state.fromPage,
                                toPage: state.toPage,
                                onFromIncrement: cubit.incrementFromPage,
                                onFromDecrement: cubit.decrementFromPage,
                                onToIncrement: cubit.incrementToPage,
                                onToDecrement: cubit.decrementToPage,
                                onFromManualChanged: cubit.updateFromPage,
                                onToManualChanged: cubit.updateToPage,
                                fromError: errors['from_page'],
                                toError: errors['to_page'],
                              )
                            else
                              FieldErrorSlot(
                                error: errors['surah_id'],
                                child: SurahRecitationTab(
                                  selectedSurah: state.selectedSurah,
                                  onTap: () => _openSurahPicker(context),
                                ),
                              ),
                            AppSpacing.lg.sbH,
                            FieldErrorSlot(
                              error: errors['recited_at'],
                              child: InkWell(
                                onTap: () => _pickDate(context),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md.r,
                                ),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md.w,
                                    vertical: AppSpacing.md.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md.r,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        color: AppColor.onSurfaceVariant,
                                      ),
                                      AppSpacing.sm.sbW,
                                      Expanded(
                                        child: Text(
                                          'تاريخ التسميع: $_selectedIsoDate',
                                          style: AppTextStyle.bodyLg(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            AppSpacing.lg.sbH,
                            FieldErrorSlot(
                              error: errors['rating'],
                              child: RatingSelector(
                                selected: state.rating,
                                onChanged: cubit.selectRating,
                              ),
                            ),
                            AppSpacing.lg.sbH,
                            FieldErrorSlot(
                              error: errors['notes'],
                              child: NotesField(
                                controller: _notesController,
                                onChanged: (_) => cubit.fieldEdited('notes'),
                              ),
                            ),
                            AppSpacing.lg.sbH,
                            RecitationConfirmButton(
                              isLoading: isLoading,
                              onPressed: state.canSubmit ? submit : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

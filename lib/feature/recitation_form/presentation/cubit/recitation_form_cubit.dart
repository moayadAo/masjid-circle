// recitation_form_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/error/submit_cooldown.dart';
import 'package:masjid/core/network/submission_key.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';

import '../../../recitation_form/data/remote/recitation_form_service.dart';
import '../../data/models/recitation_input.dart';
import '../../data/models/surah_model.dart';

class RecitationFormCubit extends Cubit<RecitationFormState> {
  final RecitationFormService recitationService;
  final SubmissionKey _submissionKey;
  final SubmitCooldown _cooldown = SubmitCooldown();

  static const int _minPage = 1;
  static const int _maxPage = 604;

  RecitationFormCubit({
    required this.recitationService,
    SubmissionKey? submissionKey,
  }) : _submissionKey = submissionKey ?? SubmissionKey(),
       super(const RecitationFormState());

  // ── Tabs ────────────────────────────────────────────────────────────────

  void changeTab(RecitationFormTab tab) {
    emit(state.copyWith(selectedTab: tab));
  }

  // ── Pages counters ─────────────────────────────────────────────────────

  void incrementFromPage() => updateFromPage(state.fromPage + 1);
  void decrementFromPage() => updateFromPage(state.fromPage - 1);
  void incrementToPage() => updateToPage(state.toPage + 1);
  void decrementToPage() => updateToPage(state.toPage - 1);

  void updateFromPage(int value) {
    emit(
      state.copyWith(
        fromPage: value.clamp(_minPage, _maxPage),
        // The server checks both ends together, so either may hold the error.
        edited: const {'from_page', 'to_page'},
      ),
    );
  }

  void updateToPage(int value) {
    emit(
      state.copyWith(
        toPage: value.clamp(_minPage, _maxPage),
        edited: const {'from_page', 'to_page'},
      ),
    );
  }

  // ── Surah ───────────────────────────────────────────────────────────────

  void selectSurah(SurahModel surah) {
    emit(state.copyWith(selectedSurah: surah, edited: const {'surah_id'}));
  }

  // ── Rating ──────────────────────────────────────────────────────────────

  void selectRating(RecitationRating rating) {
    emit(state.copyWith(rating: rating, edited: const {'rating'}));
  }

  /// For inputs the page keeps itself (date, notes).
  void fieldEdited(String field) {
    if (state.fieldErrors.containsKey(field)) {
      emit(state.copyWith(edited: {field}));
    }
  }

  // ── Submit ──────────────────────────────────────────────────────────────

  Future<void> submit({
    required int cycleId,
    required int circleId,
    required int studentId,
    required String recitedAt,
    String? notes,
  }) async {
    if (!state.canSubmit) return;

    final isPages = state.selectedTab == RecitationFormTab.pages;
    final input = RecitationInput(
      cycleId: cycleId,
      circleId: circleId,
      studentId: studentId,
      recitationType: isPages ? 'pages' : 'surah',
      rating: state.rating!.apiValue,
      recitedAt: recitedAt,
      fromPage: isPages ? state.fromPage : null,
      toPage: isPages ? state.toPage : null,
      surahId: isPages ? null : state.selectedSurah!.id,
      notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
    );

    emit(state.withStatus(status: RecitationSubmissionStatus.loading));

    final response = await recitationService.createRecitation(
      input,
      clientUuid: _submissionKey.keyFor(input.toJson()),
    );
    if (isClosed) return;

    response.fold(
      (failure) {
        _submissionKey.onFailure(failure);
        _cooldown.onFailure(failure, _endCooldown);
        emit(
          state.withStatus(
            status: RecitationSubmissionStatus.failure,
            failure: failure,
            coolingDown: _cooldown.active,
          ),
        );
      },
      (result) {
        _submissionKey.clear();
        emit(
          state.withStatus(
            status: RecitationSubmissionStatus.success,
            result: result,
          ),
        );
      },
    );
  }

  void _endCooldown() {
    if (!isClosed) emit(state.copyWith(coolingDown: false));
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

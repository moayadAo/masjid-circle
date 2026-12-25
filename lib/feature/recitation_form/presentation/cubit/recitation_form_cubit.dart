import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/recitation_input.dart';
import '../../data/models/surah_model.dart';

class RecitationFormCubit extends Cubit<RecitationFormState> {
  RecitationFormCubit({
    required this.repository,
    this.replaces,
    String? clientUuid,
  }) : _clientUuid = clientUuid ?? const Uuid().v4(),
       super(const RecitationFormState());

  final RecitationsRepository repository;

  /// A refused recitation this form corrects.
  final String? replaces;

  /// One form is one recitation, however often it is sent.
  final String _clientUuid;

  static const int _minPage = 1;
  static const int _maxPage = 604;

  /// Fills the form with a recitation that was refused, to correct it.
  Future<void> startFrom(
    RecitationInput input, {
    required Future<List<SurahModel>> Function() surahs,
  }) async {
    final surahId = input.surahId;
    emit(
      RecitationFormState(
        selectedTab: surahId == null
            ? RecitationFormTab.pages
            : RecitationFormTab.surah,
        fromPage: input.fromPage ?? _minPage,
        toPage: input.toPage ?? _minPage,
        rating: RecitationRating.values
            .where((r) => r.apiValue == input.rating)
            .firstOrNull,
      ),
    );
    if (surahId == null) return;
    final surah = (await surahs()).where((s) => s.id == surahId).firstOrNull;
    if (surah != null && !isClosed) selectSurah(surah);
  }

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
    String? studentName,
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

    final outcome = await repository.create(
      input,
      clientUuid: _clientUuid,
      studentName: studentName,
      replaces: replaces,
    );
    if (isClosed) return;

    emit(
      state.withStatus(
        status: outcome is SaveRefused
            ? RecitationSubmissionStatus.failure
            : RecitationSubmissionStatus.success,
        failure: outcome is SaveRefused ? outcome.failure : null,
        outcome: outcome,
      ),
    );
  }
}

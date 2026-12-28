import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/shared/quran/page_range.dart';
import 'package:uuid/uuid.dart';

class RecitationFormCubit extends Cubit<RecitationFormState> {
  RecitationFormCubit({required this.repository, required this.args})
    : super(RecitationFormState());

  final RecitationsRepository repository;
  final RecitationFormArgs args;

  /// One form is one recitation, however often it is sent.
  final String _clientUuid = const Uuid().v4();

  /// Fills the form with the recitation to correct or edit, if there is one.
  Future<void> start({
    required Future<List<SurahModel>> Function() surahs,
  }) async {
    final input = args.initial;
    if (input == null) return;
    final part = input.part;
    emit(
      RecitationFormState(
        selectedTab: switch (part) {
          RecitedSurah() => RecitationFormTab.surah,
          RecitedAyahs() => RecitationFormTab.ayahs,
          RecitedPages() || null => RecitationFormTab.pages,
        },
        pages: part is RecitedPages ? part.range : null,
        fromAyah: part is RecitedAyahs ? part.from : 1,
        toAyah: part is RecitedAyahs ? part.to : 1,
        rating: RecitationRating.of(input.rating),
      ),
    );
    final surahId = switch (part) {
      RecitedSurah(:final surahId) || RecitedAyahs(:final surahId) => surahId,
      _ => null,
    };
    if (surahId == null) return;
    final surah = (await surahs()).where((s) => s.id == surahId).firstOrNull;
    if (surah != null && !isClosed && state.surah == null) {
      emit(state.copyWith(surah: surah));
    }
  }

  void changeTab(RecitationFormTab tab) =>
      emit(state.copyWith(selectedTab: tab));

  void updatePages(PageRange pages) => emit(
    state.copyWith(
      pages: pages,
      // The server checks both ends together, so any of them may hold the
      // error.
      edited: RecitationFormTab.pages.fields,
    ),
  );

  /// The last recitation is known, so the form starts after it: hardly any
  /// student begins at page one. What the teacher already chose stays.
  void suggestPages(PageRange next) {
    final untouched =
        args.initial == null &&
        state.selectedTab == RecitationFormTab.pages &&
        state.pages == PageRange(1, 1);
    if (untouched) emit(state.copyWith(pages: next));
  }

  void selectSurah(SurahModel surah) {
    if (surah.id == state.surah?.id) return;
    emit(
      state.copyWith(
        surah: surah,
        fromAyah: 1,
        toAyah: 1,
        edited: RecitationFormTab.ayahs.fields,
      ),
    );
  }

  void updateAyahs({int? from, int? to}) => emit(
    state.copyWith(
      fromAyah: from,
      toAyah: to,
      edited: const {'from_ayah', 'to_ayah'},
    ),
  );

  void selectRating(RecitationRating rating) =>
      emit(state.copyWith(rating: rating, edited: const {'rating'}));

  /// For inputs the page keeps itself (date, notes).
  void fieldEdited(String field) {
    if (state.fieldErrors.containsKey(field)) {
      emit(state.copyWith(edited: {field}));
    }
  }

  Future<void> submit({required String recitedAt, String notes = ''}) async {
    if (!state.canSubmit) return;

    final note = notes.trim();
    final input = RecitationInput(
      cycleId: args.cycleId,
      circleId: args.circleId,
      studentId: args.studentId,
      part: state.part,
      rating: state.rating!.apiValue,
      recitedAt: recitedAt,
      notes: note.isEmpty ? null : note,
    );
    emit(state.withStatus(status: RecitationSubmissionStatus.loading));

    final edits = args.edits;
    final outcome = edits == null
        ? await repository.create(
            input,
            clientUuid: _clientUuid,
            studentName: args.studentName,
            replaces: args.replaces,
          )
        : await repository.update(edits, input, studentName: args.studentName);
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

import 'package:flutter/foundation.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid/shared/quran/page_range.dart';

enum RecitationFormTab {
  surah('سور'),
  ayahs('آيات'),
  pages('صفحات');

  const RecitationFormTab(this.label);
  final String label;

  /// The inputs of this tab, as the server names them.
  Set<String> get fields => switch (this) {
    surah => const {'surah_id'},
    ayahs => const {'surah_id', 'from_ayah', 'to_ayah'},
    pages => const {'from_page', 'from_half', 'to_page', 'to_half'},
  };
}

enum RecitationRating {
  good('good'),
  veryGood('very_good'),
  excellent('excellent'),
  failed('failed');

  const RecitationRating(this.apiValue);
  final String apiValue;

  static RecitationRating? of(String? apiValue) =>
      values.where((rating) => rating.apiValue == apiValue).firstOrNull;
}

enum RecitationSubmissionStatus { idle, loading, success, failure }

@immutable
class RecitationFormState {
  RecitationFormState({
    this.selectedTab = RecitationFormTab.pages,
    PageRange? pages,
    this.surah,
    this.fromAyah = 1,
    this.toAyah = 1,
    this.rating,
    this.submissionStatus = RecitationSubmissionStatus.idle,
    this.failure,
    this.fieldErrors = const {},
    this.outcome,
  }) : pages = pages ?? PageRange(1, 1);

  final RecitationFormTab selectedTab;
  final PageRange pages;

  /// Shared by the two tabs that need one.
  final SurahModel? surah;
  final int fromAyah;
  final int toAyah;
  final RecitationRating? rating;

  final RecitationSubmissionStatus submissionStatus;

  /// Why the last submit failed.
  final Failure? failure;

  /// Server messages by field name, until the field is edited.
  final Map<String, String> fieldErrors;

  /// What became of the save, once it is done.
  final SaveOutcome? outcome;

  bool get isSaving => submissionStatus == RecitationSubmissionStatus.loading;

  /// Inputs on screen now. Errors about anything else go to the banner.
  Set<String> get visibleFields => {
    ...selectedTab.fields,
    'rating',
    'recited_at',
    'notes',
  };

  /// What the open tab says was recited, or null while it is not complete.
  RecitedPart? get part => switch (selectedTab) {
    RecitationFormTab.pages => pages.isValid ? RecitedPages(pages) : null,
    RecitationFormTab.surah => surah == null ? null : RecitedSurah(surah!.id),
    RecitationFormTab.ayahs =>
      surah == null || fromAyah > toAyah
          ? null
          : RecitedAyahs(surah!.id, fromAyah, toAyah),
  };

  bool get canSubmit => part != null && rating != null && !isSaving;

  /// A change made by the user. [edited] lists the fields whose old error no
  /// longer applies. It also ends the previous attempt, so its failure is not
  /// announced again.
  RecitationFormState copyWith({
    RecitationFormTab? selectedTab,
    PageRange? pages,
    SurahModel? surah,
    int? fromAyah,
    int? toAyah,
    RecitationRating? rating,
    Set<String> edited = const {},
  }) => RecitationFormState(
    selectedTab: selectedTab ?? this.selectedTab,
    pages: pages ?? this.pages,
    surah: surah ?? this.surah,
    fromAyah: fromAyah ?? this.fromAyah,
    toAyah: toAyah ?? this.toAyah,
    rating: rating ?? this.rating,
    fieldErrors: {
      for (final e in fieldErrors.entries)
        if (!edited.contains(e.key)) e.key: e.value,
    },
  );

  /// The same inputs with a new submission status.
  RecitationFormState withStatus({
    required RecitationSubmissionStatus status,
    Failure? failure,
    SaveOutcome? outcome,
  }) => RecitationFormState(
    selectedTab: selectedTab,
    pages: pages,
    surah: surah,
    fromAyah: fromAyah,
    toAyah: toAyah,
    rating: rating,
    submissionStatus: status,
    failure: failure,
    fieldErrors: failure?.fieldErrors ?? const {},
    outcome: outcome,
  );
}

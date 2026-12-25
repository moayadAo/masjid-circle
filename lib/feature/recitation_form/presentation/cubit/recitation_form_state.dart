// recitation_form_state.dart

import 'package:masjid/core/error/failure.dart';

import '../../data/models/recitation_model.dart';
import '../../data/models/surah_model.dart';

/// Which tab of the recitation form is active.
enum RecitationFormTab { pages, surah }

/// The available ratings a teacher can give.
enum RecitationRating { good, veryGood, excellent, failed }

extension RecitationRatingApi on RecitationRating {
  /// Value expected by the API (`good` | `very_good` | `excellent`).
  String get apiValue {
    switch (this) {
      case RecitationRating.good:
        return 'good';
      case RecitationRating.veryGood:
        return 'very_good';
      case RecitationRating.excellent:
        return 'excellent';
      case RecitationRating.failed:
        return 'failed';
    }
  }
}

/// Status of the "create recitation" submission.
enum RecitationSubmissionStatus { idle, loading, success, failure }

class RecitationFormState {
  final RecitationFormTab selectedTab;

  // Pages tab
  final int fromPage;
  final int toPage;

  // Surah tab
  final SurahModel? selectedSurah;

  // Rating
  final RecitationRating? rating;

  // Submission
  final RecitationSubmissionStatus submissionStatus;

  /// Why the last submit failed.
  final Failure? failure;

  /// Server messages by field name, until the field is edited.
  final Map<String, String> fieldErrors;

  /// The server asked us to wait before trying again.
  final bool coolingDown;
  final RecitationModel? result;

  const RecitationFormState({
    this.selectedTab = RecitationFormTab.pages,
    this.fromPage = 1,
    this.toPage = 1,
    this.selectedSurah,
    this.rating,
    this.submissionStatus = RecitationSubmissionStatus.idle,
    this.failure,
    this.fieldErrors = const {},
    this.coolingDown = false,
    this.result,
  });

  /// Inputs on screen now. Errors about anything else go to the banner.
  Set<String> get visibleFields => {
    if (selectedTab == RecitationFormTab.pages) ...{
      'from_page',
      'to_page',
    } else
      'surah_id',
    'rating',
    'recited_at',
    'notes',
  };

  bool get canSubmit {
    final hasContent = selectedTab == RecitationFormTab.pages
        ? toPage >= fromPage
        : selectedSurah != null;

    return hasContent &&
        rating != null &&
        !coolingDown &&
        submissionStatus != RecitationSubmissionStatus.loading;
  }

  /// A change made by the user. [edited] lists the fields whose old error no
  /// longer applies.
  RecitationFormState copyWith({
    RecitationFormTab? selectedTab,
    int? fromPage,
    int? toPage,
    SurahModel? selectedSurah,
    RecitationRating? rating,
    bool? coolingDown,
    Set<String> edited = const {},
  }) {
    return RecitationFormState(
      selectedTab: selectedTab ?? this.selectedTab,
      fromPage: fromPage ?? this.fromPage,
      toPage: toPage ?? this.toPage,
      selectedSurah: selectedSurah ?? this.selectedSurah,
      rating: rating ?? this.rating,
      coolingDown: coolingDown ?? this.coolingDown,
      fieldErrors: {
        for (final e in fieldErrors.entries)
          if (!edited.contains(e.key)) e.key: e.value,
      },
      // Any interaction ends the previous attempt, so its failure is not
      // announced again.
    );
  }

  /// Returns a copy with the submission status updated, keeping all
  /// form fields as they are.
  RecitationFormState withStatus({
    required RecitationSubmissionStatus status,
    Failure? failure,
    bool coolingDown = false,
    RecitationModel? result,
  }) {
    return RecitationFormState(
      selectedTab: selectedTab,
      fromPage: fromPage,
      toPage: toPage,
      selectedSurah: selectedSurah,
      rating: rating,
      submissionStatus: status,
      failure: failure,
      fieldErrors: failure?.fieldErrors ?? const {},
      coolingDown: coolingDown,
      result: result,
    );
  }
}

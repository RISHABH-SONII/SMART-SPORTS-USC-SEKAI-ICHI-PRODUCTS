import '../models/court_schedule_ui_model.dart';

class AddCourtScheduleState {
  final bool isLoading;
  final bool isSaving;

  /// Original data from GET API.
  /// Used to compare before update/save.
  final List<CourtModel> originalCourts;

  /// Editable UI data.
  final List<CourtModel> courts;

  final List<Map<String, dynamic>> offers;
  final Map<String, dynamic> billing;
  final List<Map<String, dynamic>> coaches;

  final String? errorMessage;

  const AddCourtScheduleState({
    this.isLoading = false,
    this.isSaving = false,
    this.originalCourts = const [],
    this.courts = const [],
    this.offers = const [],
    this.billing = const {},
    this.coaches = const [],
    this.errorMessage,
  });

  AddCourtScheduleState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<CourtModel>? originalCourts,
    List<CourtModel>? courts,
    List<Map<String, dynamic>>? offers,
    Map<String, dynamic>? billing,
    List<Map<String, dynamic>>? coaches,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AddCourtScheduleState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      originalCourts: originalCourts ?? this.originalCourts,
      courts: courts ?? this.courts,
      offers: offers ?? this.offers,
      billing: billing ?? this.billing,
      coaches: coaches ?? this.coaches,
      errorMessage: clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}
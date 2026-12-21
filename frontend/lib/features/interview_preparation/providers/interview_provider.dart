import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../models/ai_provider_key.dart';
import '../../../models/career_guidance.dart';
import '../../../models/interview_question.dart';
import '../../../models/job_listing.dart';
import '../../../models/mock_interview_feedback.dart';
import '../../../models/resume_draft.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

class SelectedQuestionCategoryNotifier
    extends Notifier<InterviewQuestionCategory> {
  @override
  InterviewQuestionCategory build() => InterviewQuestionCategory.technical;

  void select(InterviewQuestionCategory category) {
    state = category;
    final interviewType = switch (category) {
      InterviewQuestionCategory.technical => 'TECHNICAL',
      InterviewQuestionCategory.hr => 'HR',
      InterviewQuestionCategory.top ||
      InterviewQuestionCategory.roleBased => 'MIXED',
    };
    ref
        .read(interviewSettingsProvider.notifier)
        .setInterviewType(interviewType);
    ref.read(interviewQuestionsProvider.notifier).clear();
  }
}

final selectedQuestionCategoryProvider =
    NotifierProvider<
      SelectedQuestionCategoryNotifier,
      InterviewQuestionCategory
    >(SelectedQuestionCategoryNotifier.new);

class InterviewSettings {
  const InterviewSettings({
    this.provider = AIProvider.gemini,
    this.apiKeyId,
    this.model = '',
    this.resumeId,
    this.jobId,
    this.interviewType = 'TECHNICAL',
    this.numberOfQuestions = 10,
  });

  final AIProvider provider;
  final String? apiKeyId;
  final String model;
  final String? resumeId;
  final String? jobId;
  final String interviewType;
  final int numberOfQuestions;

  InterviewSettings copyWith({
    AIProvider? provider,
    String? apiKeyId,
    bool clearApiKeyId = false,
    String? model,
    String? resumeId,
    bool clearResumeId = false,
    String? jobId,
    bool clearJobId = false,
    String? interviewType,
    int? numberOfQuestions,
  }) {
    return InterviewSettings(
      provider: provider ?? this.provider,
      apiKeyId: clearApiKeyId ? null : (apiKeyId ?? this.apiKeyId),
      model: model ?? this.model,
      resumeId: clearResumeId ? null : (resumeId ?? this.resumeId),
      jobId: clearJobId ? null : (jobId ?? this.jobId),
      interviewType: interviewType ?? this.interviewType,
      numberOfQuestions: numberOfQuestions ?? this.numberOfQuestions,
    );
  }
}

class InterviewSettingsNotifier extends Notifier<InterviewSettings> {
  @override
  InterviewSettings build() {
    ref.watch(authProvider);
    return const InterviewSettings();
  }

  void selectProvider(AIProvider provider) {
    state = state.copyWith(provider: provider, clearApiKeyId: true, model: '');
  }

  void selectApiKey(String? id) {
    state = state.copyWith(apiKeyId: id, clearApiKeyId: id == null);
  }

  void setModel(String model) {
    state = state.copyWith(model: model);
  }

  void selectResume(String? id) {
    state = state.copyWith(resumeId: id, clearResumeId: id == null);
  }

  void selectJob(String? id) {
    state = state.copyWith(jobId: id, clearJobId: id == null);
  }

  void setInterviewType(String type) {
    state = state.copyWith(interviewType: type);
  }

  void setNumberOfQuestions(int count) {
    state = state.copyWith(numberOfQuestions: count);
  }
}

final interviewSettingsProvider =
    NotifierProvider<InterviewSettingsNotifier, InterviewSettings>(
      InterviewSettingsNotifier.new,
    );

final interviewJobsProvider = FutureProvider<List<JobListing>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchPublishedJobs();
});

class InterviewQuestionsNotifier
    extends AsyncNotifier<List<InterviewQuestion>> {
  @override
  Future<List<InterviewQuestion>> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const [];
    }
    return const [];
  }

  void clear() {
    state = const AsyncValue.data([]);
  }

  Future<void> generate() async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      state = AsyncValue.error(
        const ApiException(
          message: 'Authentication required. Please sign in.',
          isUnauthorized: true,
        ),
        StackTrace.current,
      );
      return;
    }
    final settings = ref.read(interviewSettingsProvider);
    final keyId = settings.apiKeyId;
    final model = settings.model.trim();
    final resumeId = settings.resumeId;
    final jobId = settings.jobId;
    if (keyId == null ||
        keyId.isEmpty ||
        model.isEmpty ||
        resumeId == null ||
        jobId == null) {
      state = AsyncValue.error(
        const FormatException(
          'Select an active AI key, model, resume, and published job first.',
        ),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(interviewRepositoryProvider)
          .generateQuestions(
            provider: settings.provider,
            apiKeyId: keyId,
            model: model,
            resumeId: resumeId,
            jobId: jobId,
            interviewType: settings.interviewType,
            numberOfQuestions: settings.numberOfQuestions,
          ),
    );
  }
}

final interviewQuestionsProvider =
    AsyncNotifierProvider<InterviewQuestionsNotifier, List<InterviewQuestion>>(
      InterviewQuestionsNotifier.new,
    );

class CareerGuidanceNotifier extends AsyncNotifier<CareerGuidanceResponse?> {
  @override
  Future<CareerGuidanceResponse?> build() async {
    ref.watch(authProvider);
    return null;
  }

  Future<void> generate({String? targetRole}) async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      state = AsyncValue.error(
        const ApiException(
          message: 'Authentication required. Please sign in.',
          isUnauthorized: true,
        ),
        StackTrace.current,
      );
      return;
    }

    final settings = ref.read(interviewSettingsProvider);
    final keyId = settings.apiKeyId;
    final model = settings.model.trim();
    if (keyId == null || keyId.isEmpty || model.isEmpty) {
      state = AsyncValue.error(
        const FormatException(
          'Select an active AI key and enter a model before generating guidance.',
        ),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(interviewRepositoryProvider)
          .generateCareerGuidance(
            provider: settings.provider,
            apiKeyId: keyId,
            model: model,
            targetRole: targetRole,
          ),
    );
  }
}

final careerGuidanceProvider =
    AsyncNotifierProvider<CareerGuidanceNotifier, CareerGuidanceResponse?>(
      CareerGuidanceNotifier.new,
    );

/// State for interactive Mock Interview evaluation and session history.
class MockInterviewState {
  const MockInterviewState({
    this.isEvaluating = false,
    this.isLoadingHistory = false,
    this.error,
    this.historyError,
    this.history = const [],
  });

  final bool isEvaluating;
  final bool isLoadingHistory;
  final String? error;
  final String? historyError;
  final List<MockInterviewFeedback> history;

  MockInterviewState copyWith({
    bool? isEvaluating,
    bool? isLoadingHistory,
    String? error,
    bool clearError = false,
    String? historyError,
    bool clearHistoryError = false,
    List<MockInterviewFeedback>? history,
  }) {
    return MockInterviewState(
      isEvaluating: isEvaluating ?? this.isEvaluating,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      error: clearError ? null : (error ?? this.error),
      historyError: clearHistoryError
          ? null
          : (historyError ?? this.historyError),
      history: history ?? this.history,
    );
  }
}

class MockInterviewNotifier extends Notifier<MockInterviewState> {
  bool _historyLoaded = false;

  @override
  MockInterviewState build() {
    ref.watch(authProvider);
    _historyLoaded = false;
    return const MockInterviewState();
  }

  Future<void> loadHistory({bool force = false}) async {
    if (state.isLoadingHistory || (_historyLoaded && !force)) return;
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      state = state.copyWith(history: const [], clearHistoryError: true);
      return;
    }

    state = state.copyWith(isLoadingHistory: true, clearHistoryError: true);
    try {
      final history = await ref
          .read(interviewRepositoryProvider)
          .fetchInterviewHistory();
      _historyLoaded = true;
      state = state.copyWith(
        isLoadingHistory: false,
        history: history,
        clearHistoryError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoadingHistory: false, historyError: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoadingHistory: false,
        historyError: e.toString(),
      );
    }
  }

  Future<bool> submitAnswer({
    required String questionPrompt,
    required String userAnswer,
    String? targetRole,
  }) async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      state = state.copyWith(error: 'Authentication required. Please sign in.');
      return false;
    }
    final settings = ref.read(interviewSettingsProvider);
    final keyId = settings.apiKeyId;
    final model = settings.model.trim();
    if (keyId == null || keyId.isEmpty || model.isEmpty) {
      state = state.copyWith(
        error: 'Select an active AI key and model before evaluating answers.',
      );
      return false;
    }

    state = state.copyWith(isEvaluating: true, clearError: true);
    try {
      final result = await ref
          .read(interviewRepositoryProvider)
          .evaluateMockAnswer(
            provider: settings.provider,
            apiKeyId: keyId,
            model: model,
            questionPrompt: questionPrompt,
            userAnswer: userAnswer,
            targetRole: targetRole,
          );
      state = state.copyWith(
        isEvaluating: false,
        history: [result, ...state.history],
        clearHistoryError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isEvaluating: false, error: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isEvaluating: false, error: e.toString());
      return false;
    }
  }
}

final mockInterviewProvider =
    NotifierProvider<MockInterviewNotifier, MockInterviewState>(
      MockInterviewNotifier.new,
    );

/// State for the user-authored Resume Builder draft.
class ResumeBuilderNotifier extends Notifier<ResumeDraft> {
  @override
  ResumeDraft build() => const ResumeDraft();

  void updateBasicInfo({
    String? fullName,
    String? targetRole,
    String? email,
    String? phone,
    String? location,
    String? summary,
  }) {
    state = state.copyWith(
      fullName: fullName,
      targetRole: targetRole,
      email: email,
      phone: phone,
      location: location,
      summary: summary,
    );
  }

  void addSkill(String skill) {
    final trimmed = skill.trim();
    if (trimmed.isEmpty || state.skills.contains(trimmed)) return;
    state = state.copyWith(skills: [...state.skills, trimmed]);
  }

  void removeSkill(String skill) {
    state = state.copyWith(
      skills: state.skills.where((s) => s != skill).toList(),
    );
  }

  void addExperience(ExperienceItem item) {
    state = state.copyWith(experiences: [...state.experiences, item]);
  }

  void removeExperienceAt(int index) {
    final updated = List<ExperienceItem>.from(state.experiences)
      ..removeAt(index);
    state = state.copyWith(experiences: updated);
  }

  void addEducation(EducationItem item) {
    state = state.copyWith(education: [...state.education, item]);
  }

  void removeEducationAt(int index) {
    final updated = List<EducationItem>.from(state.education)..removeAt(index);
    state = state.copyWith(education: updated);
  }

  void updateExperienceAt(int index, ExperienceItem item) {
    final updated = List<ExperienceItem>.from(state.experiences);
    updated[index] = item;
    state = state.copyWith(experiences: updated);
  }

  void updateEducationAt(int index, EducationItem item) {
    final updated = List<EducationItem>.from(state.education);
    updated[index] = item;
    state = state.copyWith(education: updated);
  }

  void addProject(ResumeProject project) {
    state = state.copyWith(projects: [...state.projects, project]);
  }

  void updateProjectAt(int index, ResumeProject project) {
    final updated = List<ResumeProject>.from(state.projects);
    updated[index] = project;
    state = state.copyWith(projects: updated);
  }

  void removeProjectAt(int index) {
    final updated = List<ResumeProject>.from(state.projects)..removeAt(index);
    state = state.copyWith(projects: updated);
  }

  Future<String?> saveToServer() async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return 'Sign in as a candidate to save your resume draft.';
    }
    try {
      final saved = await ref
          .read(interviewRepositoryProvider)
          .saveResumeDraft(state);
      state = saved;
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> loadFromServer() async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) return null;
    final draftBeforeRequest = state;
    try {
      final loaded = await ref
          .read(interviewRepositoryProvider)
          .fetchResumeDraft();
      if (identical(state, draftBeforeRequest)) {
        state = loaded;
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<Uint8List> downloadPdf() async {
    final session = ref.read(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      throw const ApiException(
        message: 'Sign in as a candidate to download your resume.',
        isUnauthorized: true,
      );
    }
    final repository = ref.read(interviewRepositoryProvider);
    final saved = await repository.saveResumeDraft(state);
    state = saved;
    return repository.downloadResumeDraftPdf();
  }

  void reset() => state = const ResumeDraft();
}

final resumeBuilderProvider =
    NotifierProvider<ResumeBuilderNotifier, ResumeDraft>(
      ResumeBuilderNotifier.new,
    );

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/api_exception.dart';
import '../../../models/career_guidance_article.dart';
import '../../../models/interview_question.dart';
import '../../../models/mock_interview_feedback.dart';
import '../../../models/resume_draft.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

class SelectedQuestionCategoryNotifier
    extends Notifier<InterviewQuestionCategory> {
  @override
  InterviewQuestionCategory build() => InterviewQuestionCategory.top;

  void select(InterviewQuestionCategory category) => state = category;
}

final selectedQuestionCategoryProvider =
    NotifierProvider<SelectedQuestionCategoryNotifier, InterviewQuestionCategory>(
      SelectedQuestionCategoryNotifier.new,
    );

final interviewQuestionsProvider = FutureProvider<List<InterviewQuestion>>((
  ref,
) async {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) {
    return const [];
  }
  final category = ref.watch(selectedQuestionCategoryProvider);
  return ref.read(interviewRepositoryProvider).fetchQuestions(category: category);
});

final careerGuidanceProvider = FutureProvider<List<CareerGuidanceArticle>>((
  ref,
) async {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) {
    return const [];
  }
  return ref.read(interviewRepositoryProvider).fetchCareerGuidance();
});

/// State for interactive Mock Interview evaluation and session history.
class MockInterviewState {
  const MockInterviewState({
    this.isEvaluating = false,
    this.error,
    this.history = const [],
  });

  final bool isEvaluating;
  final String? error;
  final List<MockInterviewFeedback> history;

  MockInterviewState copyWith({
    bool? isEvaluating,
    String? error,
    bool clearError = false,
    List<MockInterviewFeedback>? history,
  }) {
    return MockInterviewState(
      isEvaluating: isEvaluating ?? this.isEvaluating,
      error: clearError ? null : (error ?? this.error),
      history: history ?? this.history,
    );
  }
}

class MockInterviewNotifier extends Notifier<MockInterviewState> {
  @override
  MockInterviewState build() => const MockInterviewState();

  Future<bool> submitAnswer({
    required String questionPrompt,
    required String userAnswer,
    String? targetRole,
  }) async {
    state = state.copyWith(isEvaluating: true, clearError: true);
    try {
      final result = await ref
          .read(interviewRepositoryProvider)
          .evaluateMockAnswer(
            questionPrompt: questionPrompt,
            userAnswer: userAnswer,
            targetRole: targetRole,
          );
      state = state.copyWith(
        isEvaluating: false,
        history: [result, ...state.history],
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

  Future<String?> saveToServer() async {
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
    try {
      final loaded = await ref
          .read(interviewRepositoryProvider)
          .fetchResumeDraft();
      state = loaded;
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  void reset() => state = const ResumeDraft();
}

final resumeBuilderProvider =
    NotifierProvider<ResumeBuilderNotifier, ResumeDraft>(
      ResumeBuilderNotifier.new,
    );

import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/career_guidance_article.dart';
import '../models/interview_question.dart';
import '../models/mock_interview_feedback.dart';
import '../models/resume_draft.dart';

/// Repository for interview questions, mock interview evaluation, guidance, and resume builder drafts.
class InterviewRepository {
  InterviewRepository(this._api);

  final ApiClient _api;

  Future<List<InterviewQuestion>> fetchQuestions({
    InterviewQuestionCategory? category,
    String? role,
  }) async {
    final data = await _api.get(
      ApiEndpoints.interviewQuestions,
      queryParameters: {
        if (category != null) 'category': category.apiValue,
        if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
      },
    );
    return _extractList(data, 'questions').map(InterviewQuestion.fromJson).toList();
  }

  Future<MockInterviewFeedback> evaluateMockAnswer({
    required String questionPrompt,
    required String userAnswer,
    String? targetRole,
  }) async {
    final data = await _api.post(
      ApiEndpoints.mockInterviewEvaluate,
      data: {
        'questionPrompt': questionPrompt.trim(),
        'userAnswer': userAnswer.trim(),
        if (targetRole != null && targetRole.trim().isNotEmpty)
          'targetRole': targetRole.trim(),
      },
    );
    if (data is Map<String, dynamic>) {
      final inner = data['evaluation'] is Map<String, dynamic>
          ? data['evaluation'] as Map<String, dynamic>
          : data;
      return MockInterviewFeedback.fromJson(inner);
    }
    throw const FormatException('Unexpected mock interview response.');
  }

  Future<List<CareerGuidanceArticle>> fetchCareerGuidance() async {
    final data = await _api.get(ApiEndpoints.careerGuidance);
    return _extractList(data, 'articles')
        .map(CareerGuidanceArticle.fromJson)
        .toList();
  }

  Future<ResumeDraft> fetchResumeDraft() async {
    final data = await _api.get(ApiEndpoints.resumeDraft);
    if (data is Map<String, dynamic>) {
      final inner = data['draft'] is Map<String, dynamic>
          ? data['draft'] as Map<String, dynamic>
          : data;
      return ResumeDraft.fromJson(inner);
    }
    return const ResumeDraft();
  }

  Future<ResumeDraft> saveResumeDraft(ResumeDraft draft) async {
    final data = await _api.put(
      ApiEndpoints.resumeDraft,
      data: draft.toJson(),
    );
    if (data is Map<String, dynamic>) {
      final inner = data['draft'] is Map<String, dynamic>
          ? data['draft'] as Map<String, dynamic>
          : data;
      return ResumeDraft.fromJson(inner);
    }
    return draft;
  }

  List<Map<String, dynamic>> _extractList(dynamic data, String altKey) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    if (data is Map<String, dynamic>) {
      final list = data['items'] ?? data['data'] ?? data[altKey];
      if (list is List) {
        return list.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }
}

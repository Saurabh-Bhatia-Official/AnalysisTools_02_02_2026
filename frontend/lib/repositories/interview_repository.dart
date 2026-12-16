import 'dart:typed_data';

import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/career_guidance.dart';
import '../models/ai_provider_key.dart';
import '../models/interview_question.dart';
import '../models/mock_interview_feedback.dart';
import '../models/resume_draft.dart';

/// Repository for interview questions, mock interview evaluation, guidance, and resume builder drafts.
class InterviewRepository {
  InterviewRepository(this._api);

  final ApiClient _api;

  Future<List<InterviewQuestion>> generateQuestions({
    required AIProvider provider,
    required String apiKeyId,
    required String model,
    required String resumeId,
    required String jobId,
    required String interviewType,
    required int numberOfQuestions,
  }) async {
    final parsedKeyId = int.tryParse(apiKeyId);
    final parsedResumeId = int.tryParse(resumeId);
    final parsedJobId = int.tryParse(jobId);
    if (parsedKeyId == null || parsedResumeId == null || parsedJobId == null) {
      throw const FormatException(
        'The selected key, resume, or job has an invalid ID.',
      );
    }

    final data = await _api.post(
      ApiEndpoints.interviewGenerate,
      data: {
        'provider': provider.apiValue,
        'apiKeyId': parsedKeyId,
        'model': model.trim(),
        'resumeId': parsedResumeId,
        'jobId': parsedJobId,
        'interviewType': interviewType,
        'numberOfQuestions': numberOfQuestions,
      },
    );
    if (data is! Map<String, dynamic> || data['questions'] is! List) {
      throw const FormatException('Unexpected generated interview response.');
    }
    final rawQuestions = data['questions'] as List;
    if (rawQuestions.any((question) => question is! Map<String, dynamic>)) {
      throw const FormatException('Generated interview questions are invalid.');
    }
    final jobTitle = data['jobTitle']?.toString();
    return rawQuestions
        .cast<Map<String, dynamic>>()
        .map(
          (question) =>
              InterviewQuestion.fromJson({...question, 'jobTitle': ?jobTitle}),
        )
        .toList();
  }

  Future<MockInterviewFeedback> evaluateMockAnswer({
    required AIProvider provider,
    required String apiKeyId,
    required String model,
    required String questionPrompt,
    required String userAnswer,
    String? targetRole,
  }) async {
    final parsedKeyId = int.tryParse(apiKeyId);
    if (parsedKeyId == null) {
      throw const FormatException('The selected AI API key has an invalid ID.');
    }
    final data = await _api.post(
      ApiEndpoints.interviewEvaluate,
      data: {
        'provider': provider.apiValue,
        'apiKeyId': parsedKeyId,
        'model': model.trim(),
        'question': questionPrompt.trim(),
        'candidateAnswer': userAnswer.trim(),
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

  Future<List<MockInterviewFeedback>> fetchInterviewHistory() async {
    final data = await _api.get(ApiEndpoints.interviewHistory);
    if (data is! List) {
      throw const FormatException('Unexpected interview history response.');
    }
    if (data.any((item) => item is! Map<String, dynamic>)) {
      throw const FormatException(
        'Interview history contains invalid entries.',
      );
    }
    return data
        .cast<Map<String, dynamic>>()
        .map(MockInterviewFeedback.fromJson)
        .toList();
  }

  Future<CareerGuidanceResponse> generateCareerGuidance({
    required AIProvider provider,
    required String apiKeyId,
    required String model,
    String? targetRole,
  }) async {
    final parsedKeyId = int.tryParse(apiKeyId);
    if (parsedKeyId == null) {
      throw const FormatException('The selected AI API key has an invalid ID.');
    }
    final data = await _api.post(
      ApiEndpoints.careerGuidance,
      data: {
        'provider': provider.apiValue,
        'apiKeyId': parsedKeyId,
        'model': model.trim(),
        if (targetRole != null && targetRole.trim().isNotEmpty)
          'targetRole': targetRole.trim(),
      },
    );
    if (data is Map<String, dynamic>) {
      return CareerGuidanceResponse.fromJson(data);
    }
    throw const FormatException('Unexpected career guidance response.');
  }

  Future<ResumeDraft> fetchResumeDraft() async {
    final data = await _api.get(ApiEndpoints.resumeDraft);
    if (data is Map<String, dynamic>) {
      final inner = data['draft'] is Map<String, dynamic>
          ? data['draft'] as Map<String, dynamic>
          : data;
      return ResumeDraft.fromJson(inner);
    }
    throw const FormatException('Unexpected resume builder draft response.');
  }

  Future<ResumeDraft> saveResumeDraft(ResumeDraft draft) async {
    final data = await _api.put(ApiEndpoints.resumeDraft, data: draft.toJson());
    if (data is Map<String, dynamic>) {
      final inner = data['draft'] is Map<String, dynamic>
          ? data['draft'] as Map<String, dynamic>
          : data;
      return ResumeDraft.fromJson(inner);
    }
    throw const FormatException('Unexpected saved resume draft response.');
  }

  Future<Uint8List> downloadResumeDraftPdf() {
    return _api.download(ApiEndpoints.resumeDraftPdf);
  }
}

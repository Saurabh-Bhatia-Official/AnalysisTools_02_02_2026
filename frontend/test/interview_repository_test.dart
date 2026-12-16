import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/ai_provider_key.dart';
import 'package:frontend/models/resume_draft.dart';
import 'package:frontend/repositories/interview_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

typedef _ResponseHandler = Future<ResponseBody> Function(
  RequestOptions options,
);

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this._handle);

  final _ResponseHandler _handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handle(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'interview generation, answer evaluation, and history use backend DTOs',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'interview-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final evaluation = {
        'id': 31,
        'questionPrompt': 'Describe a production issue you resolved.',
        'userAnswer':
            'I investigated the service logs and corrected the slow query.',
        'clarityScore': 82,
        'relevanceScore': 91,
        'feedback': 'A relevant answer with a clear action.',
        'suggestions': ['Include the measured result.'],
        'submittedAt': '2026-12-16T10:00:00',
        'provider': 'GEMINI',
        'model': 'gemini-2.5-flash',
        'targetRole': 'Backend Engineer',
      };
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        final response = switch (options.uri.path) {
          '/api/ai/interview/generate' => {
            'interviewType': 'MIXED',
            'jobTitle': 'Backend Engineer',
            'provider': 'GEMINI',
            'model': 'gemini-2.5-flash',
            'questions': [
              {
                'id': 'question-1',
                'category': 'TECHNICAL',
                'question': 'How do you design a REST API?',
                'keyPoints': ['Resource modeling'],
                'sampleApproach': 'Start with the client use cases.',
              },
            ],
          },
          '/api/ai/interview/evaluate' => evaluation,
          '/api/ai/interview/history' => [evaluation],
          '/api/ai/career-guidance' => {
            'targetRole': 'Platform Engineer',
            'summary': 'Build on your backend experience with cloud skills.',
            'careerPaths': [
              {
                'title': 'Platform Engineer',
                'description': 'A progression from backend engineering.',
                'fitScore': 87,
                'nextSteps': ['Build a deployment project.'],
              },
            ],
            'skillGaps': [
              {
                'skill': 'Kubernetes',
                'currentLevel': 'Not listed',
                'targetLevel': 'Intermediate',
                'rationale': 'Common in platform roles.',
                'recommendation': 'Deploy a service to a local cluster.',
              },
            ],
            'recommendedSkills': ['Cloud architecture', 'Kubernetes'],
            'learningRoadmap': [
              {
                'title': 'Cloud foundations',
                'duration': '4 weeks',
                'objective': 'Deploy and monitor a small service.',
                'skills': ['Cloud architecture'],
                'actions': ['Build a deployment pipeline.'],
              },
            ],
            'provider': 'GEMINI',
            'model': 'gemini-2.5-flash',
            'generatedAt': '2026-12-16T10:00:00',
          },
          _ => throw StateError('Unexpected AI path: ${options.uri.path}'),
        };
        return ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = InterviewRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final questions = await repository.generateQuestions(
        provider: AIProvider.gemini,
        apiKeyId: '4',
        model: 'gemini-2.5-flash',
        resumeId: '9',
        jobId: '12',
        interviewType: 'MIXED',
        numberOfQuestions: 5,
      );
      final result = await repository.evaluateMockAnswer(
        provider: AIProvider.gemini,
        apiKeyId: '4',
        model: 'gemini-2.5-flash',
        questionPrompt: 'Describe a production issue you resolved.',
        userAnswer:
            'I investigated the service logs and corrected the slow query.',
        targetRole: 'Backend Engineer',
      );
      final history = await repository.fetchInterviewHistory();
      final guidance = await repository.generateCareerGuidance(
        provider: AIProvider.gemini,
        apiKeyId: '14',
        model: 'gemini-2.5-flash',
        targetRole: 'Platform Engineer',
      );

      expect(questions.single.category.name, 'technical');
      expect(questions.single.role, 'Backend Engineer');
      expect(questions.single.keyPoints, ['Resource modeling']);
      expect(result.id, '31');
      expect(result.clarityScore, 82);
      expect(history.single.suggestions, ['Include the measured result.']);
      expect(guidance.careerPaths.single.fitScore, 87);
      expect(guidance.skillGaps.single.skill, 'Kubernetes');
      expect(guidance.learningRoadmap.single.title, 'Cloud foundations');

      expect(requests[0].method, 'POST');
      expect(requests[0].uri.path, '/api${ApiEndpoints.interviewGenerate}');
      expect(requests[0].data, {
        'provider': 'GEMINI',
        'apiKeyId': 4,
        'model': 'gemini-2.5-flash',
        'resumeId': 9,
        'jobId': 12,
        'interviewType': 'MIXED',
        'numberOfQuestions': 5,
      });
      expect(requests[1].uri.path, '/api${ApiEndpoints.interviewEvaluate}');
      expect(requests[1].data, {
        'provider': 'GEMINI',
        'apiKeyId': 4,
        'model': 'gemini-2.5-flash',
        'question': 'Describe a production issue you resolved.',
        'candidateAnswer':
            'I investigated the service logs and corrected the slow query.',
        'targetRole': 'Backend Engineer',
      });
      expect(requests[2].method, 'GET');
      expect(requests[2].uri.path, '/api${ApiEndpoints.interviewHistory}');
      expect(requests[3].method, 'POST');
      expect(requests[3].uri.path, '/api${ApiEndpoints.careerGuidance}');
      expect(requests[3].data, {
        'provider': 'GEMINI',
        'apiKeyId': 14,
        'model': 'gemini-2.5-flash',
        'targetRole': 'Platform Engineer',
      });
      expect(
        requests.every(
          (request) =>
              request.headers['Authorization'] == 'Bearer interview-token',
        ),
        isTrue,
      );
    },
  );

  test(
    'resume builder draft is candidate-scoped and supports PDF download',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'builder-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final responseDraft = {
        'fullName': 'Jordan Candidate',
        'targetRole': 'Platform Engineer',
        'email': 'jordan@example.com',
        'phone': '555-0101',
        'location': 'Remote',
        'summary': 'Builds reliable backend services.',
        'skills': ['Java', 'Kubernetes'],
        'experiences': [
          {
            'title': 'Backend Engineer',
            'company': 'Example Co',
            'period': '2022-2025',
            'description': 'Built APIs.',
          },
        ],
        'education': [
          {
            'degree': 'Computer Science',
            'institution': 'Example University',
            'period': '2018-2022',
            'grade': 'Honors',
          },
        ],
        'projects': [
          {
            'name': 'Deployment Portal',
            'role': 'Creator',
            'period': '2025',
            'description': 'Automated service deployments.',
            'technologies': ['Java', 'Docker'],
          },
        ],
      };
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        if (options.uri.path == '/api/resume-builder/draft/pdf') {
          return ResponseBody.fromBytes(
            [0x25, 0x50, 0x44, 0x46],
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        }
        final response = switch ((options.method, options.uri.path)) {
          ('GET', '/api/resume-builder/draft') => responseDraft,
          ('PUT', '/api/resume-builder/draft') => options.data,
          _ => throw StateError(
            'Unexpected builder route: ${options.uri.path}',
          ),
        };
        return ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = InterviewRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final loaded = await repository.fetchResumeDraft();
      final edited = loaded.copyWith(
        targetRole: 'Senior Platform Engineer',
        projects: [
          ...loaded.projects,
          const ResumeProject(name: 'New project', technologies: ['Flutter']),
        ],
      );
      final saved = await repository.saveResumeDraft(edited);
      final pdf = await repository.downloadResumeDraftPdf();

      expect(loaded.education.single.grade, 'Honors');
      expect(loaded.projects.single.technologies, ['Java', 'Docker']);
      expect(saved.targetRole, 'Senior Platform Engineer');
      expect(saved.projects, hasLength(2));
      expect(pdf, [0x25, 0x50, 0x44, 0x46]);
      expect(requests[0].method, 'GET');
      expect(requests[0].uri.path, '/api${ApiEndpoints.resumeDraft}');
      expect(requests[1].method, 'PUT');
      expect(requests[1].uri.path, '/api${ApiEndpoints.resumeDraft}');
      expect(
        (requests[1].data as Map<String, dynamic>)['projects'],
        hasLength(2),
      );
      expect(requests[2].method, 'GET');
      expect(requests[2].uri.path, '/api${ApiEndpoints.resumeDraftPdf}');
      expect(
        requests.every(
          (request) =>
              request.headers['Authorization'] == 'Bearer builder-token',
        ),
        isTrue,
      );
    },
  );
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_exception.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/ai_provider_key.dart';
import 'package:frontend/repositories/ai_provider_key_repository.dart';
import 'package:frontend/repositories/analysis_repository.dart';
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
    'AI analysis uses provider DTO, maps result, history, and PDF route',
    () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'stale-persisted-token',
      });
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final result = {
        'atsScore': 84,
        'scoreExplanation': 'Strong relevant experience.',
        'strengths': ['Relevant project experience'],
        'weaknesses': ['Summary needs focus'],
        'missingSkills': ['Kubernetes'],
        'suggestions': ['Quantify project outcomes.'],
        'summary': 'A strong candidate profile.',
      };
      final analysisJson = {
        'id': 29,
        'resumeId': 12,
        'resumeFileName': 'resume.pdf',
        'analyzedAt': '2026-12-16T10:00:00',
        'provider': 'OPENAI',
        'model': 'gpt-test',
        'result': jsonEncode(result),
      };
      final pdfBytes = Uint8List.fromList([37, 80, 68, 70]);
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        if (options.responseType == ResponseType.bytes) {
          return ResponseBody.fromBytes(
            pdfBytes,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        }
        final response =
            options.method == 'GET' && options.uri.path == '/api/ai/analyses'
            ? [analysisJson]
            : analysisJson;
        return ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final api = ApiClient(storageService: storage, dio: dio);
      final analysisRepository = AnalysisRepository(api);

      final analysis = await analysisRepository.analyzeResume(
        '12',
        options: const ResumeAnalysisOptions(
          provider: AIProvider.openAI,
          apiKeyId: '4',
          model: 'gpt-test',
          jobDescription: 'Build mobile apps.',
        ),
        accessToken: 'current-session-token',
      );
      final history = await analysisRepository.fetchAnalyses(
        accessToken: 'current-session-token',
      );
      final loaded = await analysisRepository.fetchAnalysisById(
        '29',
        accessToken: 'current-session-token',
      );
      final pdf = await analysisRepository.downloadAnalysisPdf(
        '29',
        accessToken: 'current-session-token',
      );

      expect(analysis.overallAtsScore, 84);
      expect(analysis.strengths.single.title, 'Relevant project experience');
      expect(analysis.areasToImprove.single.title, 'Summary needs focus');
      expect(analysis.missingKeywords, ['Kubernetes']);
      expect(analysis.optimizationSuggestions, ['Quantify project outcomes.']);
      expect(history.single.id, '29');
      expect(loaded.provider, 'OPENAI');
      expect(pdf, pdfBytes);
      expect(requests[0].method, 'POST');
      expect(requests[0].uri.path, '/api${ApiEndpoints.analyzeResume}');
      expect(requests[0].data, {
        'provider': 'OPENAI',
        'apiKeyId': 4,
        'model': 'gpt-test',
        'resumeId': 12,
        'analysisType': 'COMPLETE',
        'jobDescription': 'Build mobile apps.',
      });
      expect(requests[1].uri.path, '/api${ApiEndpoints.analysisHistory}');
      expect(requests[3].uri.path, '/api${ApiEndpoints.analysisPdf('29')}');
      expect(
        requests[0].headers['Authorization'],
        'Bearer current-session-token',
      );
      expect(
        requests[1].headers['Authorization'],
        'Bearer current-session-token',
      );
      expect(
        requests[3].headers['Authorization'],
        'Bearer current-session-token',
      );
    },
  );

  test(
    'API key CRUD uses backend paths and only parses masked responses',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'ai-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        if (options.method == 'DELETE') {
          return ResponseBody.fromString('', 204);
        }
        final response = {
          'id': 8,
          'provider': 'ANTHROPIC',
          'keyName': 'Personal Claude',
          'maskedKey': '************9876',
          'active': options.method == 'PATCH' ? false : true,
          'createdAt': '2026-12-16T10:00:00',
        };
        final body =
            options.method == 'GET' && options.uri.path == '/api/ai/keys'
            ? [response]
            : response;
        return ResponseBody.fromString(
          jsonEncode(body),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = AIProviderKeyRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final listed = await repository.fetchKeys();
      final key = await repository.addKey(
        provider: AIProvider.claude,
        keyName: 'Personal Claude',
        apiKey: 'secret-key',
      );
      final updated = await repository.updateKey(
        id: '8',
        keyName: 'Personal Claude',
        apiKey: 'replacement-key',
      );
      final deactivated = await repository.setActive('8', active: false);
      await repository.deleteKey('8');

      expect(key.provider, AIProvider.claude);
      expect(key.maskedKey, '************9876');
      expect(updated.id, '8');
      expect(deactivated.active, isFalse);
      expect(listed.single.provider, AIProvider.claude);
      expect(requests[0].uri.path, '/api${ApiEndpoints.aiProviderKeys}');
      expect(requests[1].data, {
        'provider': 'ANTHROPIC',
        'keyName': 'Personal Claude',
        'apiKey': 'secret-key',
      });
      expect(requests[2].method, 'PUT');
      expect(requests[2].uri.path, '/api${ApiEndpoints.aiProviderKey('8')}');
      expect(requests[3].method, 'PATCH');
      expect(
        requests[3].uri.path,
        '/api${ApiEndpoints.aiProviderKeyStatus('8', active: false)}',
      );
      expect(requests[4].method, 'DELETE');
    },
  );

  test('provider errors are specific and only temporary 429/503 failures are retryable', () async {
    Future<ApiException> mapProviderFailure(
      String provider,
      int providerStatus,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((_) async {
        return ResponseBody.fromString(
          jsonEncode({
            'status': 502,
            'provider': provider,
            'providerStatusCode': providerStatus,
            'retryable': providerStatus == 429 || providerStatus == 503,
            'message': '$provider API returned HTTP $providerStatus',
          }),
          502,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      try {
        await ApiClient(
          storageService: storage,
          dio: dio,
        ).post(ApiEndpoints.analyzeResume);
        fail('Expected the provider failure to be mapped.');
      } on ApiException catch (error) {
        return error;
      }
    }

    final retryableProviderFailures = {
      'Gemini': 503,
      'OpenAI': 429,
      'Claude': 503,
      'Groq': 503,
    };
    for (final entry in retryableProviderFailures.entries) {
      final error = await mapProviderFailure(entry.key, entry.value);
      expect(error.isRetryable, isTrue);
      expect(error.statusCode, 502);
      expect(
        error.message,
        contains(entry.key == 'Groq' ? 'Llama (Groq)' : entry.key),
      );
    }

    final providerAuthenticationError = await mapProviderFailure('Gemini', 401);
    final providerValidationError = await mapProviderFailure('Gemini', 400);
    expect(providerAuthenticationError.isRetryable, isFalse);
    expect(providerAuthenticationError.message, contains('API key'));
    expect(providerValidationError.isRetryable, isFalse);
    expect(providerValidationError.message, contains('selected model'));
  });

  test(
    'backend authentication and validation failures are not retryable',
    () async {
      Future<ApiException> mapBackendFailure(int statusCode) async {
        SharedPreferences.setMockInitialValues({});
        final storage = await StorageService.create(
          secureTokenStore: InMemorySecureTokenStore(),
        );
        final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
        dio.httpClientAdapter = _CallbackAdapter((_) async {
          return ResponseBody.fromString(
            jsonEncode({
              'message': statusCode == 401
                  ? 'Authentication required'
                  : 'Invalid analysis request',
            }),
            statusCode,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        try {
          await ApiClient(
            storageService: storage,
            dio: dio,
          ).post(ApiEndpoints.analyzeResume);
          fail('Expected the backend failure to be mapped.');
        } on ApiException catch (error) {
          return error;
        }
      }

      final authenticationError = await mapBackendFailure(401);
      final validationError = await mapBackendFailure(400);

      expect(authenticationError.isUnauthorized, isTrue);
      expect(authenticationError.isRetryable, isFalse);
      expect(validationError.isRetryable, isFalse);
    },
  );
}

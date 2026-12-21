import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/authentication/providers/auth_provider.dart';
import 'package:frontend/features/resume_analysis/providers/analysis_provider.dart';
import 'package:frontend/models/ai_provider_key.dart';
import 'package:frontend/models/auth_session.dart';
import 'package:frontend/models/user_profile.dart';
import 'package:frontend/repositories/repositories_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

class _AuthenticatedNotifier extends AuthNotifier {
  @override
  Future<AuthSession> build() async => const AuthSession(
    token: 'current-session-token',
    user: UserProfile(
      id: '7',
      fullName: 'Candidate',
      email: 'candidate@example.test',
    ),
  );
}

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = options.method == 'GET'
        ? <dynamic>[]
        : {
            'id': 29,
            'resumeId': 12,
            'resumeFileName': 'resume.pdf',
            'analyzedAt': '2026-12-16T10:00:00',
            'provider': 'GEMINI',
            'model': 'gemini-2.5-flash',
            'result': jsonEncode({'atsScore': 84}),
          };
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('analysis history and submit use the active session token, not stale storage', () async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'stale-persisted-token',
    });
    final storage = await StorageService.create(
      secureTokenStore: InMemorySecureTokenStore(),
    );
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()))
      ..httpClientAdapter = adapter;
    final api = ApiClient(storageService: storage, dio: dio);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_AuthenticatedNotifier.new),
        apiClientProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    await container.read(analysisProvider.future);
    await container
        .read(analysisProvider.notifier)
        .analyzeResume(
          '12',
          options: const ResumeAnalysisOptions(
            provider: AIProvider.gemini,
            apiKeyId: '4',
            model: 'gemini-2.5-flash',
          ),
        );

    expect(adapter.requests, hasLength(2));
    expect(
      adapter.requests.map((request) => request.headers['Authorization']),
      everyElement('Bearer current-session-token'),
    );
    expect(adapter.requests.last.method, 'POST');
  });
}

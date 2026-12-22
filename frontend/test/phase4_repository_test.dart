import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/repositories/admin_repository.dart';
import 'package:frontend/repositories/job_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'job discovery endpoints map scored and trending job envelopes',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'candidate-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final job = {
        'id': 55,
        'title': 'Platform Engineer',
        'companyName': 'Portal',
        'location': 'Remote',
        'jobType': 'FULL_TIME',
        'description': 'Build systems',
        'requiredSkills': ['Java', 'Spring'],
        'matchPercentage': 100,
        'status': 'PUBLISHED',
        'moderationStatus': 'APPROVED',
      };
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _Adapter((options) {
        requests.add(options);
        final item = options.path.endsWith('/trending')
            ? {'job': job, 'applicationCount': 17, 'periodDays': 30}
            : {'job': job, 'relevanceScore': 90, 'reason': 'Matches 2 skills'};
        return ResponseBody.fromString(
          jsonEncode({
            'items': [item],
            'page': 0,
            'totalPages': 1,
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = JobRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final recommendations = await repository.fetchRecommendations();
      final similar = await repository.fetchSimilarJobs('55');
      final trending = await repository.fetchTrendingJobs();

      expect(recommendations.single.relevanceScore, 90);
      expect(recommendations.single.recommendationReason, 'Matches 2 skills');
      expect(similar.single.id, '55');
      expect(trending.single.applicationCount, 17);
      expect(requests.map((request) => request.uri.path), [
        '/api${ApiEndpoints.jobRecommendations}',
        '/api${ApiEndpoints.similarJobs('55')}',
        '/api${ApiEndpoints.trendingJobs}',
      ]);
      expect(requests.first.headers['Authorization'], 'Bearer candidate-token');
    },
  );

  test(
    'admin repository sends filters and status or moderation mutations',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'admin-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _Adapter((options) {
        requests.add(options);
        final value = options.path.contains('/users')
            ? {
                'id': 8,
                'name': 'Morgan',
                'email': 'm@example.com',
                'role': 'ADMIN',
                'status': 'ACTIVE',
              }
            : {
                'id': 72,
                'title': 'QA Engineer',
                'companyName': 'Portal',
                'location': 'Remote',
                'jobType': 'FULL_TIME',
                'description': 'QA',
                'requiredSkills': [],
                'status': 'PUBLISHED',
                'moderationStatus': 'APPROVED',
              };
        if (options.method == 'GET') {
          return ResponseBody.fromString(
            jsonEncode({
              'items': [value],
              'page': 0,
              'totalPages': 1,
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode(value),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = AdminRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final users = await repository.searchUsers(
        search: 'Morgan',
        role: 'ADMIN',
        status: 'ACTIVE',
      );
      await repository.updateUserStatus('8', 'SUSPENDED');
      await repository.updateUserRole('8', 'CANDIDATE');
      final jobs = await repository.searchJobs(
        search: 'QA',
        moderationStatus: 'APPROVED',
      );
      await repository.moderateJob('72', 'REJECTED');

      expect(users.items.single.email, 'm@example.com');
      expect(jobs.items.single.id, '72');
      expect(requests[0].uri.path, '/api${ApiEndpoints.adminUsers}');
      expect(requests[0].queryParameters['role'], 'ADMIN');
      expect(requests[1].data, {'status': 'SUSPENDED'});
      expect(requests[2].data, {'role': 'CANDIDATE'});
      expect(requests[3].uri.path, '/api${ApiEndpoints.adminJobs}');
      expect(
        requests[4].uri.path,
        '/api${ApiEndpoints.adminJobModeration('72')}',
      );
      expect(requests[4].data, {'status': 'REJECTED'});
    },
  );
}

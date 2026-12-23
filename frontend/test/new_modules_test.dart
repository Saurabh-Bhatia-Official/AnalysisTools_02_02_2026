import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/profile/widgets/profile_completeness_card.dart';
import 'package:frontend/models/admin_analytics_stats.dart';
import 'package:frontend/models/user_profile.dart';
import 'package:frontend/repositories/admin_repository.dart';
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

  test('profile completion is calculated from actual profile sections', () {
    const profile = UserProfile(
      id: 'candidate-1',
      fullName: 'Sam Candidate',
      email: 'sam@example.com',
      phone: '+1 555 0100',
      location: 'Toronto',
      skills: ['Dart'],
      experiences: [],
      education: [],
      jobPreferences: JobPreferences(targetRoles: ['Flutter Developer']),
    );

    final summary = ProfileCompletionSummary.fromProfile(profile);

    expect(summary.completedCount, 3);
    expect(summary.percentage, 60);
    expect(summary.missingSections, ['Experience', 'Education']);
  });

  test('admin analytics reads real dashboard response and API route', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'admin-token'});
    final storage = await StorageService.create(
      secureTokenStore: InMemorySecureTokenStore(),
    );
    RequestOptions? request;
    final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
    dio.httpClientAdapter = _Adapter((options) {
      request = options;
      return ResponseBody.fromString(
        jsonEncode({
          'totalUsers': 20,
          'totalCandidates': 18,
          'totalJobs': 7,
          'publishedJobs': 5,
          'totalApplications': 9,
          'pendingApplications': 3,
          'shortlistedApplications': 2,
          'acceptedApplications': 1,
          'rejectedApplications': 3,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final stats = await AdminRepository(
      ApiClient(storageService: storage, dio: dio),
    ).fetchAnalytics();

    expect(request?.uri.path, '/api${ApiEndpoints.adminDashboardStats}');
    expect(request?.headers['Authorization'], 'Bearer admin-token');
    expect(stats.totalCandidates, 18);
    expect(stats.pendingApplications, 3);
    expect(stats.totalRecruiters, isNull);
    expect(stats.totalCompanies, isNull);
  });

  test('admin analytics rejects missing required response data', () {
    expect(
      () => AdminAnalyticsStats.fromJson({'totalUsers': 1}),
      throwsFormatException,
    );
  });
}

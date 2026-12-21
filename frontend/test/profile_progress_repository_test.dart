import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/progress_snapshot.dart';
import 'package:frontend/repositories/profile_repository.dart';
import 'package:frontend/repositories/progress_repository.dart';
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

  test('preserves missing monthly ATS scores as null', () {
    final metric = MonthlyProgressPoint.fromJson({
      'monthLabel': 'Dec 2026',
      'averageAtsScore': null,
      'applicationsCount': 0,
      'interviewsCount': 2,
    });

    expect(metric.averageAtsScore, isNull);
    expect(metric.interviewsCount, 2);
  });

  test(
    'profile, dashboard and progress calls use authenticated backend contracts',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'phase5-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final profileResponse = {
        'id': 7,
        'fullName': 'Alex Candidate',
        'email': 'candidate@example.com',
        'role': 'CANDIDATE',
        'headline': 'Java Developer',
        'phone': '555-0100',
        'location': 'Remote',
        'jobPreferences': {
          'targetRoles': ['Backend Engineer'],
          'preferredLocations': ['Remote'],
          'jobTypes': ['FULL_TIME'],
          'remoteOnly': true,
        },
        'skills': ['Java', 'Spring Boot'],
        'experiences': [
          {
            'title': 'Developer',
            'company': 'Example Inc',
            'period': '2022 - Present',
            'description': 'Build services',
          },
        ],
        'education': [
          {
            'degree': 'BSc',
            'institution': 'Example University',
            'period': '2018 - 2022',
            'grade': 'A',
          },
        ],
        'createdAt': '2026-01-01T10:00:00',
      };
      final dashboardResponse = {
        'totalResumes': 2,
        'appliedJobs': 4,
        'savedJobs': 3,
        'latestAtsScore': 86.5,
        'averageMatchScore': 72.0,
      };
      final progressResponse = {
        'analysisHistory': [
          {
            'id': 12,
            'resumeFileName': 'resume.pdf',
            'atsScore': 86.5,
            'analyzedAt': '2026-12-01T10:00:00',
          },
        ],
        'jobMatchingHistory': [
          {
            'id': 21,
            'roleTitle': 'Backend Engineer',
            'companyName': 'Example Inc',
            'matchPercentage': 75,
            'matchedAt': '2026-12-02T10:00:00',
          },
        ],
        'applicationHistory': [
          {
            'id': 21,
            'jobTitle': 'Backend Engineer',
            'companyName': 'Example Inc',
            'status': 'SHORTLISTED',
            'appliedAt': '2026-12-02T10:00:00',
          },
        ],
        'monthlyMetrics': [
          {
            'monthLabel': 'Dec 2026',
            'averageAtsScore': 86.5,
            'applicationsCount': 1,
            'interviewsCount': 2,
          },
        ],
        'careerMilestones': [
          {
            'label': 'Complete your career profile',
            'progress': 0.83,
            'detail': '5 of 6 profile sections complete.',
          },
        ],
      };

      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        final response = options.method == 'PUT'
            ? {
                ...profileResponse,
                ...Map<String, dynamic>.from(options.data as Map),
              }
            : switch (options.uri.path) {
                '/api${ApiEndpoints.profile}' => profileResponse,
                '/api${ApiEndpoints.dashboardStats}' => dashboardResponse,
                '/api${ApiEndpoints.progressOverview}' => progressResponse,
                _ => throw StateError(
                  'Unexpected API request: ${options.uri.path}',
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

      final api = ApiClient(storageService: storage, dio: dio);
      final profileRepository = ProfileRepository(api);
      final profile = await profileRepository.fetchProfile();
      final updated = await profileRepository.updateProfile(
        profile.copyWith(fullName: 'Alex Updated'),
      );
      final stats = await profileRepository.fetchDashboardStats();
      final progress = await ProgressRepository(api).fetchProgressOverview();

      expect(profile.fullName, 'Alex Candidate');
      expect(profile.jobPreferences.remoteOnly, isTrue);
      expect(profile.experiences.single.company, 'Example Inc');
      expect(updated.fullName, 'Alex Updated');
      expect(stats.totalResumes, 2);
      expect(stats.appliedJobs, 4);
      expect(stats.savedJobs, 3);
      expect(stats.latestAtsScore, 86.5);
      expect(progress.analysisHistory.single.atsScore, 86.5);
      expect(progress.jobMatchingHistory.single.matchPercentage, 75);
      expect(progress.applicationHistory.single.status, 'SHORTLISTED');
      expect(progress.monthlyMetrics.single.applicationsCount, 1);
      expect(progress.monthlyMetrics.single.interviewsCount, 2);
      expect(progress.careerMilestones.single.progress, closeTo(0.83, 0.001));

      expect(requests[0].method, 'GET');
      expect(requests[0].uri.path, '/api${ApiEndpoints.profile}');
      expect(requests[1].method, 'PUT');
      expect(requests[1].uri.path, '/api${ApiEndpoints.profile}');
      expect(requests[1].data['fullName'], 'Alex Updated');
      expect(requests[1].data, isNot(contains('id')));
      expect(requests[1].data, isNot(contains('email')));
      expect(requests[1].data, isNot(contains('role')));
      expect(requests[2].uri.path, '/api${ApiEndpoints.dashboardStats}');
      expect(requests[3].uri.path, '/api${ApiEndpoints.progressOverview}');
      for (final request in requests) {
        expect(request.headers['Authorization'], 'Bearer phase5-token');
      }
    },
  );
}

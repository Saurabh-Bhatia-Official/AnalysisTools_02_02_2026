import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/job_draft.dart';
import 'package:frontend/repositories/job_repository.dart';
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

Future<JobRepository> _repositoryReturning(Object payload) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await StorageService.create(
    secureTokenStore: InMemorySecureTokenStore(),
  );
  final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
  dio.httpClientAdapter = _CallbackAdapter(
    (_) async => ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    ),
  );
  return JobRepository(ApiClient(storageService: storage, dio: dio));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'rejects invalid job list payloads instead of returning an empty list',
    () async {
      final repository = await _repositoryReturning({
        'jobs': ['not-a-job'],
      });

      await expectLater(
        repository.searchJobs(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'job and application calls use backend routes and DTO mappings',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'job-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final jobJson = {
        'id': 42,
        'title': 'Flutter Engineer',
        'companyName': 'Career Portal',
        'location': 'Remote',
        'jobType': 'FULL_TIME',
        'workMode': 'Remote',
        'salaryMin': 80000,
        'salaryMax': 100000,
        'description': 'Build and maintain mobile applications.',
        'requiredSkills': ['Dart', 'Flutter'],
        'matchedSkills': ['Dart'],
        'missingSkills': ['Flutter'],
        'matchPercentage': 50,
        'isApplied': false,
        'status': 'PUBLISHED',
      };
      final applicationJson = {
        'id': 91,
        'status': 'APPLIED',
        'appliedAt': '2026-12-16T10:00:00',
        'resumeId': 31,
        'job': jobJson,
      };
      final historyJson = {
        'id': 4,
        'applicationId': 91,
        'previousStatus': 'APPLIED',
        'newStatus': 'UNDER_REVIEW',
        'changedByUserId': 3,
        'changedByName': 'Alex Admin',
        'changedByRole': 'ADMIN',
        'changedAt': '2026-12-22T10:00:00',
        'resumeVersionId': 31,
        'resumeUploadedAt': '2026-12-20T09:00:00',
      };
      final savedJobJson = {...jobJson, 'isSaved': true};
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        if (options.method == 'DELETE') {
          return ResponseBody.fromString('', 204);
        }

        final path = options.uri.path;
        final response = options.method == 'PATCH'
            ? {...applicationJson, 'status': 'WITHDRAWN'}
            : path == '/api/applications/91/history'
            ? [historyJson]
            : path == '/api/applications/my-applications'
            ? [applicationJson]
            : path == '/api/applications/jobs/42'
            ? applicationJson
            : path == '/api/jobs/saved'
            ? [savedJobJson]
            : path == '/api/jobs/42/save'
            ? savedJobJson
            : path == '/api/jobs/search' ||
                  path == '/api/jobs/published' ||
                  path == '/api/jobs/my-jobs'
            ? [jobJson]
            : jobJson;
        return ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = JobRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final searched = await repository.searchJobs(
        query: ' Flutter ',
        location: 'Remote',
        skills: const ['Dart'],
        resumeId: '31',
      );
      final details = await repository.fetchJobById('42', resumeId: '31');
      final published = await repository.fetchPublishedJobs();
      final applications = await repository.fetchAppliedJobs();
      final savedJobs = await repository.fetchSavedJobs();
      final application = await repository.applyToJob('42', resumeId: '31');
      final savedJob = await repository.saveJob('42');
      await repository.unsaveJob('42');
      final adminJobs = await repository.fetchMyJobs();
      final created = await repository.createJob(
        const JobDraft(
          title: 'Flutter Engineer',
          description: 'Build and maintain mobile applications.',
          companyName: 'Career Portal',
          location: 'Remote',
          employmentType: 'FULL_TIME',
          requiredSkills: ['Dart', 'Flutter'],
        ),
      );
      final updated = await repository.updateJob(
        '42',
        const JobDraft(
          title: 'Senior Flutter Engineer',
          description: 'Build and maintain mobile applications.',
          companyName: 'Career Portal',
          location: 'Remote',
          employmentType: 'FULL_TIME',
        ),
      );
      await repository.publishJob('42');
      await repository.closeJob('42');
      await repository.deleteJob('42');
      final history = await repository.fetchApplicationHistory('91');
      final withdrawn = await repository.withdrawApplication('91');

      expect(searched.single.matchPercentage, 50);
      expect(details.requiredSkills, ['Dart', 'Flutter']);
      expect(published.single.status, 'PUBLISHED');
      expect(applications.single.isApplied, isTrue);
      expect(applications.single.applicationStatus, 'APPLIED');
      expect(savedJobs.single.isSaved, isTrue);
      expect(application.resumeId, '31');
      expect(application.job.id, '42');
      expect(history.single.previousStatus, 'APPLIED');
      expect(history.single.changedByName, 'Alex Admin');
      expect(history.single.resumeVersionId, '31');
      expect(withdrawn.status, 'WITHDRAWN');
      expect(savedJob.isSaved, isTrue);
      expect(adminJobs.single.id, '42');
      expect(created.id, '42');
      expect(updated.title, 'Flutter Engineer');

      expect(requests[0].method, 'GET');
      expect(requests[0].uri.path, '/api${ApiEndpoints.jobs}');
      expect(requests[0].queryParameters, {
        'keyword': 'Flutter',
        'location': 'Remote',
        'skills': 'Dart',
        'resumeId': '31',
      });
      expect(requests[1].uri.path, '/api${ApiEndpoints.jobById('42')}');
      expect(requests[3].uri.path, '/api${ApiEndpoints.appliedJobs}');
      expect(requests[4].uri.path, '/api${ApiEndpoints.savedJobs}');
      expect(requests[5].method, 'POST');
      expect(requests[5].uri.path, '/api${ApiEndpoints.applyJob('42')}');
      expect(requests[5].data, {'resumeId': '31'});
      expect(requests[6].method, 'POST');
      expect(requests[6].uri.path, '/api${ApiEndpoints.saveJob('42')}');
      expect(requests[7].method, 'DELETE');
      expect(requests[7].uri.path, '/api${ApiEndpoints.unsaveJob('42')}');
      expect(requests[8].uri.path, '/api${ApiEndpoints.myJobs}');
      expect(requests[9].method, 'POST');
      expect(requests[9].uri.path, '/api${ApiEndpoints.jobCollection}');
      expect(requests[9].data['requiredSkills'], ['Dart', 'Flutter']);
      expect(requests[10].method, 'PUT');
      expect(requests[11].uri.path, '/api${ApiEndpoints.publishJob('42')}');
      expect(requests[12].uri.path, '/api${ApiEndpoints.closeJob('42')}');
      expect(requests[13].method, 'DELETE');
      expect(requests[13].uri.path, '/api${ApiEndpoints.jobById('42')}');
      expect(requests[14].method, 'GET');
      expect(
        requests[14].uri.path,
        '/api${ApiEndpoints.applicationHistory('91')}',
      );
      expect(requests[15].method, 'PATCH');
      expect(
        requests[15].uri.path,
        '/api${ApiEndpoints.withdrawApplication('91')}',
      );
      expect(requests.first.headers['Authorization'], 'Bearer job-token');
    },
  );
}

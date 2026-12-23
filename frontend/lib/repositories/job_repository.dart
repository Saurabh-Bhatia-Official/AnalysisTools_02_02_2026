import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/job_application.dart';
import '../models/application_history_entry.dart';
import '../models/job_draft.dart';
import '../models/job_listing.dart';

/// Repository for job search, administration, applications, and saved jobs.
class JobRepository {
  JobRepository(this._api);

  final ApiClient _api;

  Future<List<JobListing>> searchJobs({
    String? query,
    String? location,
    List<String> skills = const [],
    String? resumeId,
  }) async {
    final params = <String, dynamic>{
      'keyword': ?_nonEmpty(query),
      'location': ?_nonEmpty(location),
      'skills': ?(skills.isEmpty ? null : skills.join(',')),
      'resumeId': ?resumeId,
    };
    final data = await _api.get(ApiEndpoints.jobs, queryParameters: params);
    return _extractJobs(data);
  }

  Future<List<JobListing>> fetchPublishedJobs({String? resumeId}) async {
    final data = await _api.get(
      ApiEndpoints.publishedJobs,
      queryParameters: {'resumeId': ?resumeId},
    );
    return _extractJobs(data);
  }

  Future<List<JobListing>> fetchRecommendations({
    int page = 0,
    int size = 20,
  }) async {
    final data = await _api.get(
      ApiEndpoints.jobRecommendations,
      queryParameters: {'page': page, 'size': size},
    );
    return _extractDiscoveryJobs(data);
  }

  Future<List<JobListing>> fetchSimilarJobs(
    String jobId, {
    int page = 0,
    int size = 8,
  }) async {
    final data = await _api.get(
      ApiEndpoints.similarJobs(jobId),
      queryParameters: {'page': page, 'size': size},
    );
    return _extractDiscoveryJobs(data);
  }

  Future<List<JobListing>> fetchTrendingJobs({
    int days = 30,
    int page = 0,
    int size = 8,
  }) async {
    final data = await _api.get(
      ApiEndpoints.trendingJobs,
      queryParameters: {'days': days, 'page': page, 'size': size},
    );
    return _extractDiscoveryJobs(data);
  }

  Future<JobListing> fetchJobById(String jobId, {String? resumeId}) async {
    final data = await _api.get(
      ApiEndpoints.jobById(jobId),
      queryParameters: {'resumeId': ?resumeId},
    );
    if (data is Map<String, dynamic>) {
      return JobListing.fromJson(data);
    }
    throw const FormatException('Unexpected job response from API.');
  }

  Future<List<JobListing>> fetchMyJobs() async {
    final data = await _api.get(ApiEndpoints.myJobs);
    return _extractJobs(data);
  }

  Future<JobListing> createJob(JobDraft draft) async {
    final data = await _api.post(
      ApiEndpoints.jobCollection,
      data: draft.toJson(),
    );
    if (data is Map<String, dynamic>) {
      return JobListing.fromJson(data);
    }
    throw const FormatException('Unexpected create job response from API.');
  }

  Future<JobListing> updateJob(String jobId, JobDraft draft) async {
    final data = await _api.put(
      ApiEndpoints.jobById(jobId),
      data: draft.toJson(),
    );
    if (data is Map<String, dynamic>) {
      return JobListing.fromJson(data);
    }
    throw const FormatException('Unexpected update job response from API.');
  }

  Future<void> deleteJob(String jobId) async {
    await _api.delete(ApiEndpoints.jobById(jobId));
  }

  Future<JobListing> publishJob(String jobId) async {
    final data = await _api.put(ApiEndpoints.publishJob(jobId));
    if (data is Map<String, dynamic>) {
      return JobListing.fromJson(data);
    }
    throw const FormatException('Unexpected publish job response from API.');
  }

  Future<JobListing> closeJob(String jobId) async {
    final data = await _api.put(ApiEndpoints.closeJob(jobId));
    if (data is Map<String, dynamic>) {
      return JobListing.fromJson(data);
    }
    throw const FormatException('Unexpected close job response from API.');
  }

  Future<JobListing> setJobStatus(String jobId, String status) async {
    final data = await _api.patch(
      ApiEndpoints.jobStatus(jobId),
      data: {'status': status},
    );
    if (data is Map<String, dynamic>) return JobListing.fromJson(data);
    throw const FormatException('Unexpected job status response from API.');
  }

  Future<List<JobListing>> fetchAppliedJobs() async {
    final applications = await fetchMyApplications();
    return applications
        .map(
          (application) => application.job.copyWith(
            isApplied: true,
            applicationStatus: application.status,
          ),
        )
        .toList();
  }

  Future<List<JobApplication>> fetchMyApplications() async {
    final data = await _api.get(ApiEndpoints.appliedJobs);
    return _extractApplications(data);
  }

  Future<List<ApplicationHistoryEntry>> fetchApplicationHistory(
    String applicationId,
  ) async {
    final data = await _api.get(ApiEndpoints.applicationHistory(applicationId));
    if (data is! List) {
      throw const FormatException('Unexpected application history response.');
    }
    return data.map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException(
          'Unexpected application history entry response.',
        );
      }
      return ApplicationHistoryEntry.fromJson(entry);
    }).toList();
  }

  Future<JobApplication> withdrawApplication(String applicationId) async {
    final data = await _api.patch(
      ApiEndpoints.withdrawApplication(applicationId),
    );
    if (data is Map<String, dynamic>) {
      return JobApplication.fromJson(data);
    }
    throw const FormatException('Unexpected withdrawal response from API.');
  }

  Future<List<JobListing>> fetchSavedJobs() async {
    final data = await _api.get(ApiEndpoints.savedJobs);
    return _extractJobs(data);
  }

  Future<JobApplication> applyToJob(String jobId, {String? resumeId, String? analysisId}) async {
    final data = await _api.post(
      ApiEndpoints.applyJob(jobId),
      data: {'resumeId': ?resumeId, 'analysisId': ?analysisId},
    );
    if (data is Map<String, dynamic>) {
      return JobApplication.fromJson(data);
    }
    throw const FormatException('Unexpected application response from API.');
  }

  Future<JobListing> saveJob(String jobId) async {
    final data = await _api.post(ApiEndpoints.saveJob(jobId));
    if (data is Map<String, dynamic>) {
      final inner = data['job'] is Map<String, dynamic>
          ? data['job'] as Map<String, dynamic>
          : data;
      return JobListing.fromJson(inner);
    }
    throw const FormatException('Unexpected save job response from API.');
  }

  Future<void> unsaveJob(String jobId) async {
    await _api.delete(ApiEndpoints.unsaveJob(jobId));
  }

  List<JobListing> _extractJobs(dynamic data) {
    dynamic list;
    if (data is List) {
      list = data;
    } else if (data is Map<String, dynamic>) {
      if (data.containsKey('items')) {
        list = data['items'];
      } else if (data.containsKey('data')) {
        list = data['data'];
      } else if (data.containsKey('jobs')) {
        list = data['jobs'];
      }
    }

    if (list is! List) {
      throw const FormatException('Unexpected jobs list response from API.');
    }

    final jobs = <JobListing>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Unexpected job item in API response.');
      }
      jobs.add(JobListing.fromJson(item));
    }
    return jobs;
  }

  List<JobListing> _extractDiscoveryJobs(dynamic data) {
    if (data is! Map<String, dynamic> || data['items'] is! List) {
      throw const FormatException(
        'Unexpected job discovery response from API.',
      );
    }
    return (data['items'] as List).map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Unexpected job discovery item from API.');
      }
      return JobListing.fromJson(item);
    }).toList();
  }

  List<JobApplication> _extractApplications(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(JobApplication.fromJson)
          .toList();
    }
    throw const FormatException('Unexpected applications response from API.');
  }

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

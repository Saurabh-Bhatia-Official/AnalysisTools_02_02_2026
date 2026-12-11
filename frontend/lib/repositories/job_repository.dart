import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/job_listing.dart';

/// Repository for searching matching jobs, saving jobs, and submitting applications.
class JobRepository {
  JobRepository(this._api);

  final ApiClient _api;

  Future<List<JobListing>> searchJobs({
    String? query,
    String? location,
    List<String> skills = const [],
  }) async {
    final params = <String, dynamic>{
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (location != null && location.trim().isNotEmpty)
        'location': location.trim(),
      if (skills.isNotEmpty) 'skills': skills.join(','),
    };
    final data = await _api.get(ApiEndpoints.jobs, queryParameters: params);
    return _extractJobs(data);
  }

  Future<List<JobListing>> fetchAppliedJobs() async {
    final data = await _api.get(ApiEndpoints.appliedJobs);
    return _extractJobs(data);
  }

  Future<List<JobListing>> fetchSavedJobs() async {
    final data = await _api.get(ApiEndpoints.savedJobs);
    return _extractJobs(data);
  }

  Future<JobListing> applyToJob(String jobId, {String? resumeId}) async {
    final data = await _api.post(
      ApiEndpoints.applyJob(jobId),
      data: {'resumeId': ?resumeId},
    );
    if (data is Map<String, dynamic>) {
      final inner = data['job'] is Map<String, dynamic>
          ? data['job'] as Map<String, dynamic>
          : data;
      return JobListing.fromJson(inner);
    }
    throw const FormatException('Unexpected apply response from API.');
  }

  Future<JobListing> toggleSaveJob(String jobId) async {
    final data = await _api.post(ApiEndpoints.saveJob(jobId));
    if (data is Map<String, dynamic>) {
      final inner = data['job'] is Map<String, dynamic>
          ? data['job'] as Map<String, dynamic>
          : data;
      return JobListing.fromJson(inner);
    }
    throw const FormatException('Unexpected save job response from API.');
  }

  List<JobListing> _extractJobs(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(JobListing.fromJson)
          .toList();
    }
    if (data is Map<String, dynamic>) {
      final list = data['items'] ?? data['data'] ?? data['jobs'];
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(JobListing.fromJson)
            .toList();
      }
    }
    return const [];
  }
}

import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/admin_user.dart';
import '../models/admin_analytics_stats.dart';
import '../models/job_listing.dart';

class AdminPage<T> {
  const AdminPage({
    required this.items,
    required this.page,
    required this.totalPages,
  });
  final List<T> items;
  final int page;
  final int totalPages;
}

class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  Future<AdminAnalyticsStats> fetchAnalytics() async {
    final data = await _api.get(ApiEndpoints.adminDashboardStats);
    if (data is Map<String, dynamic>) {
      return AdminAnalyticsStats.fromJson(data);
    }
    throw const FormatException('Unexpected administrator analytics response.');
  }

  Future<AdminPage<AdminUser>> searchUsers({
    String search = '',
    String? role,
    String? status,
    int page = 0,
  }) async {
    final data = await _api.get(
      ApiEndpoints.adminUsers,
      queryParameters: {
        'search': search.trim().isEmpty ? null : search.trim(),
        'role': role,
        'status': status,
        'page': page,
        'size': 20,
      },
    );
    if (data is! Map<String, dynamic> || data['items'] is! List) {
      throw const FormatException('Unexpected administrator user response.');
    }
    return AdminPage(
      items: (data['items'] as List)
          .whereType<Map<String, dynamic>>()
          .map(AdminUser.fromJson)
          .toList(),
      page: (data['page'] as num?)?.toInt() ?? page,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 0,
    );
  }

  Future<AdminUser> updateUserStatus(String id, String status) async {
    final data = await _api.patch(
      ApiEndpoints.adminUserStatus(id),
      data: {'status': status},
    );
    if (data is Map<String, dynamic>) return AdminUser.fromJson(data);
    throw const FormatException('Unexpected administrator status response.');
  }

  Future<AdminUser> updateUserRole(String id, String role) async {
    final data = await _api.patch(
      ApiEndpoints.adminUserRole(id),
      data: {'role': role},
    );
    if (data is Map<String, dynamic>) return AdminUser.fromJson(data);
    throw const FormatException('Unexpected administrator role response.');
  }

  Future<AdminPage<JobListing>> searchJobs({
    String search = '',
    String? status,
    String? moderationStatus,
    int page = 0,
  }) async {
    final data = await _api.get(
      ApiEndpoints.adminJobs,
      queryParameters: {
        'search': search.trim().isEmpty ? null : search.trim(),
        'status': status,
        'moderationStatus': moderationStatus,
        'page': page,
        'size': 20,
      },
    );
    if (data is! Map<String, dynamic> || data['items'] is! List) {
      throw const FormatException('Unexpected administrator job response.');
    }
    return AdminPage(
      items: (data['items'] as List)
          .whereType<Map<String, dynamic>>()
          .map(JobListing.fromJson)
          .toList(),
      page: (data['page'] as num?)?.toInt() ?? page,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 0,
    );
  }

  Future<JobListing> moderateJob(String id, String status) async {
    final data = await _api.patch(
      ApiEndpoints.adminJobModeration(id),
      data: {'status': status},
    );
    if (data is Map<String, dynamic>) return JobListing.fromJson(data);
    throw const FormatException('Unexpected job moderation response.');
  }
}
